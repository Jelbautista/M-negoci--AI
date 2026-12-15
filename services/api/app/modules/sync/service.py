"""Servidor de sincronización (módulo M; SYNC_STRATEGY §4, ADR-002).

Push: cada operación se aplica en SU PROPIA transacción, en orden de ``device_seq``:

1. bloqueo consultivo por dispositivo (dos lotes del mismo celular no se aplican en paralelo);
2. ``op_id`` ya visto: mismo hash -> se devuelve el resultado guardado (``duplicate``);
   hash distinto -> ``sync.op_conflict`` (defecto del cliente, no se guarda);
3. ``device_seq`` ocupado por otra operación -> ``sync.seq_conflict`` (no se guarda);
4. permiso del rol para esa operación;
5. el módulo dueño aplica la operación dentro de un *savepoint*; las restricciones diferidas se
   verifican ahí mismo (``SET CONSTRAINTS ALL IMMEDIATE``);
6. se guarda ``sync_events`` con el resultado: ``applied`` o ``rejected`` (con código). Un rechazo
   también se guarda, para que un reenvío obtenga la misma respuesta.
Errores inesperados -> ``retry`` (nada se guarda; el cliente reintenta con backoff).
"""

import hashlib
import json
from collections.abc import Awaitable, Callable
from dataclasses import dataclass
from datetime import UTC, datetime
from typing import Any
from uuid import UUID

import structlog
from pydantic import ValidationError
from sqlalchemy import select, text, update
from sqlalchemy.exc import IntegrityError
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.db import tenant_transaction
from app.core.errors import AppError
from app.core.oplog import OpContext
from app.modules.businesses.models import Device
from app.modules.catalog import service as catalog
from app.modules.customers import service as customers
from app.modules.finance import service as finance
from app.modules.identity.permissions import has_permission
from app.modules.inventory import service as inventory
from app.modules.purchasing import service as purchasing
from app.modules.sales import service as sales
from app.modules.sales.models import Sale
from app.modules.sync.models import SyncChange, SyncEvent

log = structlog.get_logger(__name__)

Handler = Callable[[AsyncSession, OpContext, dict[str, Any]], Awaitable[dict[str, Any]]]


@dataclass(frozen=True)
class OpSpec:
    entity_type: str
    permission: str
    handler: Handler
    entity_id_path: tuple[str, ...]  # dónde está el id de la entidad dentro del payload


OPS: dict[str, OpSpec] = {
    "product.upsert": OpSpec("product", "catalog.write", catalog.upsert_product, ("product", "id")),
    "sale.complete": OpSpec("sale", "sales.create", sales.complete_sale, ("id",)),
    # La vendedora puede pedir la anulación; el servicio exige sales.void o un PIN que lo autorice.
    "sale.void": OpSpec("sale", "sales.create", sales.void_sale, ("id",)),
    "payment.record": OpSpec("payment", "payments.create", sales.record_payment, ("id",)),
    "payment.void": OpSpec("payment", "payments.void", sales.void_payment, ("id",)),
    "customer.upsert": OpSpec("customer", "customers.create", customers.upsert_customer, ("id",)),
    "inventory.adjust": OpSpec("inventory_movement", "inventory.adjust", inventory.adjust, ("id",)),
    "inventory.count": OpSpec("inventory_movement", "inventory.count", inventory.count, ("id",)),
    "supplier.upsert": OpSpec("supplier", "purchases.write", purchasing.upsert_supplier, ("id",)),
    "purchase.receive": OpSpec("purchase", "purchases.write", purchasing.receive_purchase, ("id",)),
    "purchase.void": OpSpec("purchase", "purchases.write", purchasing.void_purchase, ("id",)),
    "cash.open": OpSpec("cash_session", "cash.operate", finance.open_cash, ("id",)),
    "cash.close": OpSpec("cash_session", "cash.operate", finance.close_cash, ("id",)),
    "expense.record": OpSpec("expense", "expenses.write", finance.record_expense, ("id",)),
    "expense.void": OpSpec("expense", "expenses.write", finance.void_expense, ("id",)),
}


def stored_payload(op_type: str, payload: dict[str, Any]) -> dict[str, Any]:
    """Copia para ``sync_events`` sin secretos: el PIN de autorización nunca se guarda (TH-09)."""
    auth = payload.get("authorization")
    if isinstance(auth, dict) and "pin" in auth:
        return {**payload, "authorization": {**auth, "pin": "***"}}
    return payload


@dataclass(frozen=True)
class IncomingOp:
    op_id: UUID
    device_seq: int
    op_type: str
    entity_type: str
    entity_id: UUID
    occurred_at: datetime
    client_created_at: datetime
    payload: dict[str, Any]


@dataclass(frozen=True)
class Member:
    business_id: UUID
    user_id: UUID
    install_id: UUID
    role_code: str
    permissions: tuple[str, ...]


def payload_hash(op: IncomingOp) -> str:
    canonical = json.dumps(
        {
            "op_type": op.op_type,
            "entity_type": op.entity_type,
            "entity_id": str(op.entity_id),
            "device_seq": op.device_seq,
            "occurred_at": op.occurred_at.isoformat(),
            "payload": op.payload,
        },
        sort_keys=True,
        separators=(",", ":"),
        ensure_ascii=False,
    )
    return "sha256:" + hashlib.sha256(canonical.encode()).hexdigest()


def _result(
    op: IncomingOp, status: str, result: dict[str, Any] | None = None, error: dict[str, Any] | None = None
) -> dict[str, Any]:
    out: dict[str, Any] = {"op_id": str(op.op_id), "status": status}
    if result is not None:
        out["result"] = result
    if error is not None:
        out["error"] = error
    return out


def _error(code: str, detail: str | None = None, user_message: str | None = None) -> dict[str, Any]:
    return {k: v for k, v in {"code": code, "detail": detail, "user_message": user_message}.items() if v}


def _dig(payload: dict[str, Any], path: tuple[str, ...]) -> Any:
    value: Any = payload
    for key in path:
        if not isinstance(value, dict):
            return None
        value = value.get(key)
    return value


async def apply_batch(
    member: Member, device_id: UUID, device_code: int, ops: list[IncomingOp], skew_ms: int | None
) -> list[dict[str, Any]]:
    results = []
    for op in sorted(ops, key=lambda o: o.device_seq):
        try:
            results.append(await _apply_one(member, device_id, device_code, op, skew_ms))
        except Exception:
            log.exception("sync_apply_failed", op_type=op.op_type, op_id=str(op.op_id))
            results.append(_result(op, "retry", error=_error("server.error")))
    return results


async def _apply_one(
    member: Member, device_id: UUID, device_code: int, op: IncomingOp, skew_ms: int | None
) -> dict[str, Any]:
    phash = payload_hash(op)
    async with tenant_transaction(member.business_id) as session:
        await session.execute(text("SELECT pg_advisory_xact_lock(hashtext(:k))"), {"k": f"sync:{device_id}"})

        seen = await session.get(SyncEvent, op.op_id)
        if seen is not None:
            if seen.payload_hash != phash:
                return _result(
                    op, "rejected", error=_error("sync.op_conflict", "mismo op_id con contenido distinto")
                )
            error = _error(seen.error_code) if seen.error_code else None
            return _result(op, "duplicate", result=seen.result, error=error)

        taken = await session.scalar(
            select(SyncEvent.op_id).where(
                SyncEvent.device_id == device_id, SyncEvent.device_seq == op.device_seq
            )
        )
        if taken is not None:
            return _result(
                op, "rejected", error=_error("sync.seq_conflict", f"device_seq {op.device_seq} ya usado")
            )

        last_seq = await session.scalar(
            select(SyncEvent.device_seq)
            .where(SyncEvent.device_id == device_id)
            .order_by(SyncEvent.device_seq.desc())
            .limit(1)
        )
        if last_seq is not None and op.device_seq > last_seq + 1:
            log.warning("sync_seq_gap", device_id=str(device_id), expected=last_seq + 1, got=op.device_seq)

        status, result, error_code, error = await _dispatch(session, member, device_id, device_code, op)
        session.add(
            SyncEvent(
                op_id=op.op_id,
                business_id=member.business_id,
                device_id=device_id,
                device_seq=op.device_seq,
                op_type=op.op_type,
                entity_type=op.entity_type,
                entity_id=op.entity_id,
                payload=stored_payload(op.op_type, op.payload),
                payload_hash=phash,
                status=status,
                result=result,
                error_code=error_code,
                client_created_at=op.client_created_at,
                client_clock_skew_ms=skew_ms,
            )
        )
        await session.flush()
    if status == "applied":
        return _result(op, "applied", result=result)
    return _result(op, "rejected", result=result or None, error=error)


async def _dispatch(
    session: AsyncSession, member: Member, device_id: UUID, device_code: int, op: IncomingOp
) -> tuple[str, dict[str, Any], str | None, dict[str, Any] | None]:
    spec = OPS.get(op.op_type)
    if spec is None:
        return "rejected", {}, "sync.unknown_op", _error("sync.unknown_op", op.op_type)
    if op.entity_type != spec.entity_type or str(_dig(op.payload, spec.entity_id_path)) != str(op.entity_id):
        return (
            "rejected",
            {},
            "validation.invalid",
            _error("validation.invalid", "entity_type/entity_id no coinciden con el contenido"),
        )
    needed = [spec.permission]
    if op.op_type == "sale.complete" and op.payload.get("payments"):
        needed.append("payments.create")
    missing = [p for p in needed if not has_permission(member.permissions, p)]
    if missing:
        return (
            "rejected",
            {},
            "authz.forbidden",
            _error(
                "authz.forbidden", f"falta el permiso {missing[0]}", "Tu usuario no tiene permiso para esto."
            ),
        )

    ctx = OpContext(
        business_id=member.business_id,
        user_id=member.user_id,
        device_id=device_id,
        device_code=device_code,
        role_code=member.role_code,
        permissions=member.permissions,
        op_id=op.op_id,
        occurred_at=op.occurred_at,
    )
    try:
        async with session.begin_nested():
            result = await spec.handler(session, ctx, op.payload)
            await session.execute(text("SET CONSTRAINTS ALL IMMEDIATE"))
    except AppError as exc:
        return "rejected", {}, exc.code, _error(exc.code, exc.detail or exc.title, exc.user_message)
    except ValidationError as exc:
        detail = "; ".join(f"{'.'.join(str(p) for p in e['loc'])}: {e['msg']}" for e in exc.errors()[:5])
        return "rejected", {}, "validation.invalid", _error("validation.invalid", detail)
    except IntegrityError as exc:
        return "rejected", {}, "validation.integrity", _error("validation.integrity", str(exc.orig)[:300])
    if ctx.warnings:
        result = {**result, "warnings": ctx.warnings}
    return "applied", result, None, None


# --------------------------------------------------------------------------------------------- pull


async def changes_since(member: Member, device_id: UUID, since: int, limit: int) -> dict[str, Any]:
    include_costs = has_permission(member.permissions, "reports.read")
    sees_all_sales = has_permission(member.permissions, "sales.read")
    async with tenant_transaction(member.business_id) as session:
        rows = (
            await session.scalars(
                select(SyncChange).where(SyncChange.seq > since).order_by(SyncChange.seq).limit(limit + 1)
            )
        ).all()
        has_more = len(rows) > limit
        page = rows[:limit]
        latest: dict[tuple[str, UUID], SyncChange] = {}
        for change in page:
            latest[(change.entity_type, change.entity_id)] = change
        out = []
        for change in sorted(latest.values(), key=lambda c: c.seq):
            data: Any
            if change.entity_type == "product":
                data = await catalog.product_view(session, change.entity_id, include_costs)
            elif change.entity_type == "stock_level":
                data = {
                    "variant_id": str(change.entity_id),
                    "levels": await inventory.stock_view(session, change.entity_id),
                }
            elif change.entity_type == "customer":
                data = await sales.customer_view(session, change.entity_id)
            elif change.entity_type == "supplier":
                data = await purchasing.supplier_view(session, change.entity_id)
            elif change.entity_type == "purchase":
                if not has_permission(member.permissions, "purchases.read"):
                    continue
                data = await purchasing.purchase_view(session, change.entity_id)
            elif change.entity_type == "expense":
                if not has_permission(member.permissions, "expenses.read"):
                    continue
                data = await finance.expense_view(session, change.entity_id)
            elif change.entity_type == "cash_session":
                data = await finance.cash_session_view(session, change.entity_id)
                if data is None or (data["device_id"] != str(device_id) and not include_costs):
                    continue
            elif change.entity_type == "sale":
                sale = await session.get(Sale, change.entity_id)
                if sale is None or (not sees_all_sales and sale.created_by != member.user_id):
                    continue
                data = await sales.sale_view(session, change.entity_id, include_costs)
            else:
                continue
            if data is None:
                continue
            out.append(
                {
                    "seq": change.seq,
                    "entity_type": change.entity_type,
                    "entity_id": str(change.entity_id),
                    "change_type": change.change_type,
                    "version": change.entity_version,
                    "data": data,
                }
            )
        next_since = page[-1].seq if page else since
        await session.execute(update(Device).where(Device.id == device_id).values(last_pull_seq=next_since))
    return {"changes": out, "next_since": next_since, "has_more": has_more}


def now_utc() -> datetime:
    return datetime.now(UTC)
