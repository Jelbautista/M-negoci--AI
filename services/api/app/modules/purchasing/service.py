"""Proveedores y compras (módulo E; MODULE_SPECS E, US-E-01…04).

Costo promedio ponderado al recibir:
    base  = max(stock_previo, 0)
    nuevo = (base × costo_previo + cantidad × costo_unitario) / (base + cantidad)
con 4 decimales (HALF_UP). Con stock previo negativo o cero, el costo nuevo es el de la compra: el stock
negativo (ventas sin compra registrada) no debe distorsionar el costo.
"""

from datetime import date
from decimal import ROUND_HALF_UP, Decimal
from typing import Any, Literal
from uuid import UUID

from pydantic import BaseModel, Field, model_validator
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.errors import AppError
from app.core.money import round2
from app.core.money_types import Money, Quantity, UnitPrice
from app.core.oplog import OpContext, record_change
from app.modules.audit import service as audit
from app.modules.catalog.models import Product, ProductVariant
from app.modules.inventory import service as inventory
from app.modules.inventory.models import StockLevel
from app.modules.purchasing.models import Purchase, PurchaseItem, Supplier

FOUR = Decimal("0.0001")


class SupplierPayload(BaseModel):
    id: UUID
    name: str = Field(min_length=1, max_length=160)
    doc_type: Literal["RUC", "DNI", "NONE"] = "NONE"
    doc_number: str | None = Field(default=None, pattern=r"^[0-9]{8}([0-9]{3})?$")
    phone: str | None = Field(default=None, max_length=20)


async def upsert_supplier(session: AsyncSession, ctx: OpContext, payload: dict[str, Any]) -> dict[str, Any]:
    data = SupplierPayload.model_validate(payload)
    if data.doc_type != "NONE" and not data.doc_number:
        raise AppError(code="validation.invalid", title="Falta el número de documento", status=422)
    supplier = await session.get(Supplier, data.id, with_for_update=True)
    if supplier is None:
        supplier = Supplier(id=data.id, business_id=ctx.business_id, name=data.name.strip())
        session.add(supplier)
    else:
        supplier.name = data.name.strip()
        supplier.version += 1
    supplier.doc_type = data.doc_type
    supplier.doc_number = data.doc_number if data.doc_type != "NONE" else None
    supplier.phone = data.phone
    await session.flush()
    await record_change(session, ctx, "supplier", supplier.id, version=supplier.version)
    return {"supplier_id": str(supplier.id), "version": supplier.version}


class PurchaseItemIn(BaseModel):
    id: UUID
    variant_id: UUID
    quantity: Quantity
    unit_cost: UnitPrice | None = None
    line_total: Money | None = None

    @model_validator(mode="after")
    def _one_cost(self) -> "PurchaseItemIn":
        if (self.unit_cost is None) == (self.line_total is None):
            raise ValueError("indique costo unitario o total de la línea (uno de los dos)")
        if self.quantity <= 0:
            raise ValueError("la cantidad debe ser mayor que cero")
        return self


class PurchasePayload(BaseModel):
    id: UUID
    supplier_id: UUID | None = None
    establishment_id: UUID | None = None
    purchase_date: date
    supplier_doc_kind: Literal["factura", "boleta", "guia", "nota", "ninguno"] | None = None
    supplier_doc_ref: str | None = Field(default=None, max_length=40)
    payment_status: Literal["paid", "pending"] = "paid"
    payment_method: Literal["cash", "yape", "plin", "card", "transfer", "other"] | None = None
    items: list[PurchaseItemIn] = Field(min_length=1, max_length=300)
    total: Money
    notes: str | None = Field(default=None, max_length=500)


def weighted_average(stock: Decimal, cost: Decimal, quantity: Decimal, unit_cost: Decimal) -> Decimal:
    base = max(stock, Decimal(0))
    if base + quantity <= 0:
        return unit_cost
    return ((base * cost + quantity * unit_cost) / (base + quantity)).quantize(FOUR, rounding=ROUND_HALF_UP)


async def receive_purchase(session: AsyncSession, ctx: OpContext, payload: dict[str, Any]) -> dict[str, Any]:
    """``purchase.receive``: kardex + costo promedio en la misma transacción (US-E-01)."""
    data = PurchasePayload.model_validate(payload)
    if await session.get(Purchase, data.id) is not None:
        return {"purchase_id": str(data.id), "already_applied": True}
    if data.supplier_id is not None and await session.get(Supplier, data.supplier_id) is None:
        raise AppError(code="supplier.unknown", title="Proveedor desconocido", status=422)
    if data.payment_status == "paid" and data.payment_method is None:
        raise AppError(code="validation.invalid", title="Indique cómo se pagó la compra", status=422)

    lines: list[tuple[PurchaseItemIn, Decimal, Decimal]] = []  # (item, costo unitario, total de línea)
    for item in data.items:
        if item.line_total is not None:
            unit_cost = (item.line_total / item.quantity).quantize(FOUR, rounding=ROUND_HALF_UP)
            line_total = item.line_total
        else:
            assert item.unit_cost is not None  # noqa: S101  (garantizado por el validador)
            unit_cost = item.unit_cost
            line_total = round2(item.quantity * item.unit_cost)
        lines.append((item, unit_cost, line_total))
    total = sum((lt for _, _, lt in lines), Decimal("0.00"))
    if total != data.total:
        raise AppError(
            code="purchase.totals_mismatch",
            title="El total de la compra no cuadra con sus líneas",
            status=422,
            detail=f"enviado {data.total}, suma de líneas {total}",
        )

    establishment = data.establishment_id or await inventory.main_establishment(session, ctx.business_id)
    session.add(
        Purchase(
            id=data.id,
            business_id=ctx.business_id,
            establishment_id=establishment,
            supplier_id=data.supplier_id,
            device_id=ctx.device_id,
            status="received",
            supplier_doc_kind=data.supplier_doc_kind,
            supplier_doc_ref=data.supplier_doc_ref,
            purchase_date=data.purchase_date,
            total=total,
            payment_status=data.payment_status,
            payment_method=data.payment_method if data.payment_status == "paid" else None,
            notes=data.notes,
            created_by=ctx.user_id,
            received_at=ctx.occurred_at,
        )
    )
    await session.flush()
    costs: dict[str, str] = {}
    for item, unit_cost, line_total in lines:
        variant = await session.get(ProductVariant, item.variant_id, with_for_update=True)
        if variant is None:
            raise AppError(code="catalog.unknown_variant", title="Producto desconocido", status=422)
        product = await session.get(Product, variant.product_id)
        session.add(
            PurchaseItem(
                id=item.id,
                business_id=ctx.business_id,
                purchase_id=data.id,
                variant_id=item.variant_id,
                quantity=item.quantity,
                unit_cost=unit_cost,
                line_total=line_total,
            )
        )
        await session.flush()
        stock = await session.scalar(
            select(StockLevel.quantity).where(
                StockLevel.establishment_id == establishment, StockLevel.variant_id == item.variant_id
            )
        )
        variant.avg_cost = weighted_average(stock or Decimal(0), variant.avg_cost, item.quantity, unit_cost)
        costs[str(variant.id)] = str(variant.avg_cost)
        if product is not None and product.tracks_stock:
            await inventory.record_movement(
                session,
                ctx,
                movement_id_=inventory.movement_id(item.id, "purchase"),
                establishment_id=establishment,
                variant_id=item.variant_id,
                movement_type="purchase_receipt",
                quantity=item.quantity,
                source_type="purchase_item",
                source_id=item.id,
                unit_cost=unit_cost,
            )
        await record_change(session, ctx, "product", variant.product_id)
    await record_change(session, ctx, "purchase", data.id)
    return {"purchase_id": str(data.id), "total": str(total), "avg_costs": costs}


class PurchaseVoidPayload(BaseModel):
    id: UUID
    reason: str = Field(min_length=3, max_length=300)


async def void_purchase(session: AsyncSession, ctx: OpContext, payload: dict[str, Any]) -> dict[str, Any]:
    """``purchase.void``: movimientos inversos (US-E-04). El costo promedio no se recalcula hacia atrás:
    la anulación es un hecho nuevo y queda en el kardex y la auditoría."""
    data = PurchaseVoidPayload.model_validate(payload)
    purchase = await session.get(Purchase, data.id, with_for_update=True)
    if purchase is None:
        raise AppError(code="purchase.unknown", title="Compra desconocida", status=422)
    if purchase.status == "voided":
        return {"purchase_id": str(purchase.id), "already_voided": True}
    purchase.status = "voided"
    purchase.voided_at = ctx.occurred_at
    purchase.void_reason = data.reason
    items = (await session.scalars(select(PurchaseItem).where(PurchaseItem.purchase_id == purchase.id))).all()
    for item in items:
        tracks = await session.scalar(
            select(Product.tracks_stock)
            .join(ProductVariant, ProductVariant.product_id == Product.id)
            .where(ProductVariant.id == item.variant_id)
        )
        if tracks:
            await inventory.record_movement(
                session,
                ctx,
                movement_id_=inventory.movement_id(item.id, "purchase_void"),
                establishment_id=purchase.establishment_id,
                variant_id=item.variant_id,
                movement_type="purchase_void",
                quantity=-item.quantity,
                source_type="purchase_item",
                source_id=item.id,
                reason=data.reason,
            )
    await audit.record(
        session,
        action="purchase.void",
        actor_user_id=ctx.user_id,
        actor_device_id=ctx.device_id,
        business_id=ctx.business_id,
        entity_type="purchase",
        entity_id=purchase.id,
        before={"status": "received", "total": str(purchase.total)},
        after={"status": "voided"},
        reason=data.reason,
    )
    await record_change(session, ctx, "purchase", purchase.id)
    return {"purchase_id": str(purchase.id), "voided": True}


async def supplier_view(session: AsyncSession, supplier_id: UUID) -> dict[str, Any] | None:
    s = await session.get(Supplier, supplier_id)
    if s is None:
        return None
    return {
        "id": str(s.id),
        "name": s.name,
        "doc_type": s.doc_type,
        "doc_number": s.doc_number,
        "phone": s.phone,
    }


async def purchase_view(session: AsyncSession, purchase_id: UUID) -> dict[str, Any] | None:
    p = await session.get(Purchase, purchase_id)
    if p is None:
        return None
    return {
        "id": str(p.id),
        "supplier_id": str(p.supplier_id) if p.supplier_id else None,
        "status": p.status,
        "purchase_date": p.purchase_date.isoformat(),
        "total": str(p.total),
        "payment_status": p.payment_status,
        "payment_method": p.payment_method,
    }
