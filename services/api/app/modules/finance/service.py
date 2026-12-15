"""Caja y gastos (módulo K; US-K-01…03).

Efectivo esperado al cerrar una caja (MODULE_SPECS K):
    fondo inicial
  + cobros confirmados en efectivo de esa caja (ventas y abonos)
  − devoluciones en efectivo de esa caja
  − gastos en efectivo de esa caja
  − compras pagadas en efectivo desde ese celular mientras la caja estuvo abierta
La diferencia (contado − esperado) se registra; no se "corrige".
"""

from decimal import Decimal
from typing import Any, Literal
from uuid import UUID

from pydantic import BaseModel, Field
from sqlalchemy import func, select
from sqlalchemy.exc import IntegrityError
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.errors import AppError
from app.core.money_types import Money
from app.core.oplog import OpContext, record_change
from app.modules.audit import service as audit
from app.modules.finance.models import Expense
from app.modules.inventory import service as inventory
from app.modules.purchasing.models import Purchase
from app.modules.sales import service as sales
from app.modules.sales.models import CashSession, Payment

EXPENSE_CATEGORIES = ("rent", "utilities", "supplies", "transport", "wages", "taxes", "maintenance", "other")


class CashOpenPayload(BaseModel):
    id: UUID
    opening_amount: Money = Decimal("0.00")


async def open_cash(session: AsyncSession, ctx: OpContext, payload: dict[str, Any]) -> dict[str, Any]:
    data = CashOpenPayload.model_validate(payload)
    existing = await session.get(CashSession, data.id)
    if existing is not None:
        return {"cash_session_id": str(existing.id), "already_applied": True}
    if data.opening_amount < 0:
        raise AppError(code="validation.invalid", title="El fondo inicial no puede ser negativo", status=422)
    if await sales.open_cash_session(session, ctx.device_id) is not None:
        raise AppError(
            code="cash.already_open",
            title="Este celular ya tiene una caja abierta",
            status=409,
            user_message="Cierra la caja abierta antes de abrir otra.",
        )
    cash = CashSession(
        id=data.id,
        business_id=ctx.business_id,
        establishment_id=await inventory.main_establishment(session, ctx.business_id),
        device_id=ctx.device_id,
        opened_by=ctx.user_id,
        opened_at=ctx.occurred_at,
        opening_amount=data.opening_amount,
        status="open",
    )
    session.add(cash)
    try:
        await session.flush()
    except IntegrityError as exc:  # carrera con otra apertura del mismo celular
        raise AppError(
            code="cash.already_open", title="Este celular ya tiene una caja abierta", status=409
        ) from exc
    await record_change(session, ctx, "cash_session", cash.id)
    return {"cash_session_id": str(cash.id)}


async def expected_cash(session: AsyncSession, cash: CashSession, until: Any) -> Decimal:
    def total(kind: str) -> Any:
        return select(func.coalesce(func.sum(Payment.amount), 0)).where(
            Payment.cash_session_id == cash.id,
            Payment.status == "confirmed",
            Payment.method == "cash",
            Payment.kind == kind,
        )

    received = Decimal(await session.scalar(total("payment")) or 0)
    refunded = Decimal(await session.scalar(total("refund")) or 0)
    spent = Decimal(
        await session.scalar(
            select(func.coalesce(func.sum(Expense.amount), 0)).where(
                Expense.cash_session_id == cash.id,
                Expense.status == "recorded",
                Expense.payment_method == "cash",
            )
        )
        or 0
    )
    bought = Decimal(
        await session.scalar(
            select(func.coalesce(func.sum(Purchase.total), 0)).where(
                Purchase.device_id == cash.device_id,
                Purchase.status == "received",
                Purchase.payment_status == "paid",
                Purchase.payment_method == "cash",
                Purchase.received_at >= cash.opened_at,
                Purchase.received_at <= until,
            )
        )
        or 0
    )
    return cash.opening_amount + received - refunded - spent - bought


class CashClosePayload(BaseModel):
    id: UUID
    counted_cash: Money


async def close_cash(session: AsyncSession, ctx: OpContext, payload: dict[str, Any]) -> dict[str, Any]:
    data = CashClosePayload.model_validate(payload)
    cash = await session.get(CashSession, data.id, with_for_update=True)
    if cash is None:
        raise AppError(code="cash.unknown", title="Caja desconocida", status=422)
    if cash.status == "closed":
        return {
            "cash_session_id": str(cash.id),
            "already_closed": True,
            "expected": str(cash.expected_cash),
            "counted": str(cash.counted_cash),
        }
    if cash.device_id != ctx.device_id:
        raise AppError(
            code="cash.other_device", title="Solo se cierra desde el celular que la abrió", status=403
        )
    if data.counted_cash < 0:
        raise AppError(code="validation.invalid", title="El conteo no puede ser negativo", status=422)
    expected = await expected_cash(session, cash, ctx.occurred_at)
    cash.status = "closed"
    cash.closed_by = ctx.user_id
    cash.closed_at = ctx.occurred_at
    cash.expected_cash = expected
    cash.counted_cash = data.counted_cash
    difference = data.counted_cash - expected
    await audit.record(
        session,
        action="cash.close",
        actor_user_id=ctx.user_id,
        actor_device_id=ctx.device_id,
        business_id=ctx.business_id,
        entity_type="cash_session",
        entity_id=cash.id,
        after={"expected": str(expected), "counted": str(data.counted_cash), "difference": str(difference)},
    )
    await record_change(session, ctx, "cash_session", cash.id)
    return {
        "cash_session_id": str(cash.id),
        "expected": str(expected),
        "counted": str(data.counted_cash),
        "difference": str(difference),
    }


class ExpensePayload(BaseModel):
    id: UUID
    category: Literal["rent", "utilities", "supplies", "transport", "wages", "taxes", "maintenance", "other"]
    description: str | None = Field(default=None, max_length=300)
    amount: Money
    payment_method: Literal["cash", "yape", "plin", "card", "transfer", "other"]
    supplier_id: UUID | None = None


async def record_expense(session: AsyncSession, ctx: OpContext, payload: dict[str, Any]) -> dict[str, Any]:
    data = ExpensePayload.model_validate(payload)
    if await session.get(Expense, data.id) is not None:
        return {"expense_id": str(data.id), "already_applied": True}
    if data.amount <= 0:
        raise AppError(code="validation.invalid", title="El gasto debe ser mayor que cero", status=422)
    expense = Expense(
        id=data.id,
        business_id=ctx.business_id,
        establishment_id=await inventory.main_establishment(session, ctx.business_id),
        cash_session_id=await sales.open_cash_session(session, ctx.device_id),
        supplier_id=data.supplier_id,
        device_id=ctx.device_id,
        category=data.category,
        description=data.description,
        amount=data.amount,
        payment_method=data.payment_method,
        occurred_at=ctx.occurred_at,
        created_by=ctx.user_id,
        op_id=ctx.op_id,
    )
    session.add(expense)
    await session.flush()
    await record_change(session, ctx, "expense", expense.id)
    return {"expense_id": str(expense.id)}


class ExpenseVoidPayload(BaseModel):
    id: UUID
    reason: str = Field(min_length=3, max_length=300)


async def void_expense(session: AsyncSession, ctx: OpContext, payload: dict[str, Any]) -> dict[str, Any]:
    data = ExpenseVoidPayload.model_validate(payload)
    expense = await session.get(Expense, data.id, with_for_update=True)
    if expense is None:
        raise AppError(code="expense.unknown", title="Gasto desconocido", status=422)
    if expense.status == "voided":
        return {"expense_id": str(expense.id), "already_voided": True}
    expense.status = "voided"
    expense.void_reason = data.reason
    await audit.record(
        session,
        action="expense.void",
        actor_user_id=ctx.user_id,
        actor_device_id=ctx.device_id,
        business_id=ctx.business_id,
        entity_type="expense",
        entity_id=expense.id,
        before={"status": "recorded", "amount": str(expense.amount)},
        after={"status": "voided"},
        reason=data.reason,
    )
    await record_change(session, ctx, "expense", expense.id)
    return {"expense_id": str(expense.id), "voided": True}


async def cash_session_view(session: AsyncSession, cash_id: UUID) -> dict[str, Any] | None:
    c = await session.get(CashSession, cash_id)
    if c is None:
        return None
    return {
        "id": str(c.id),
        "device_id": str(c.device_id),
        "status": c.status,
        "opened_at": c.opened_at.isoformat(),
        "opening_amount": str(c.opening_amount),
        "closed_at": c.closed_at.isoformat() if c.closed_at else None,
        "expected_cash": str(c.expected_cash) if c.expected_cash is not None else None,
        "counted_cash": str(c.counted_cash) if c.counted_cash is not None else None,
    }


async def expense_view(session: AsyncSession, expense_id: UUID) -> dict[str, Any] | None:
    e = await session.get(Expense, expense_id)
    if e is None:
        return None
    return {
        "id": str(e.id),
        "category": e.category,
        "description": e.description,
        "amount": str(e.amount),
        "payment_method": e.payment_method,
        "occurred_at": e.occurred_at.isoformat(),
        "status": e.status,
    }
