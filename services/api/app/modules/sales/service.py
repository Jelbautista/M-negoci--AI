"""Ventas y cobros (módulos G y H): ``sale.complete``.

Reglas (MODULE_SPECS G/H, SYNC_STRATEGY §5.1, ADR-003, ADR-008):
* La venta es un hecho: se inserta con el id del celular y **nunca se rechaza por falta de stock**
  (el stock puede quedar negativo y se avisa).
* El servidor recalcula cada línea con la regla de ADR-003 y exige que coincida **exactamente** con lo
  que calculó el celular; si no, la operación se rechaza (``sale.totals_mismatch``).
* El precio de la línea es el de la venta, aunque el catálogo haya cambiado (aviso ``sale.price_drift``).
* El costo unitario lo fija el servidor (costo promedio vigente), no el celular.
* Cobros: suma ≤ total; si es menor, la diferencia es fiado y exige cliente.
"""

from datetime import datetime
from decimal import Decimal
from typing import Any, Literal
from uuid import UUID

from pydantic import BaseModel, Field, model_validator
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.errors import AppError
from app.core.money import LineAmounts, compute_line, sum_lines
from app.core.money_types import Money, Quantity, Rate, UnitPrice
from app.core.oplog import OpContext, record_change
from app.modules.catalog.models import Product, ProductVariant
from app.modules.customers.models import Customer
from app.modules.inventory import service as inventory
from app.modules.sales.models import Payment, Sale, SaleItem

PaymentMethod = Literal["cash", "yape", "plin", "card", "transfer", "other"]


class ItemIn(BaseModel):
    id: UUID
    line_no: int = Field(ge=1, le=500)
    variant_id: UUID
    description: str = Field(min_length=1, max_length=200)
    quantity: Quantity
    unit_price: UnitPrice
    discount: Money = Decimal("0.00")
    igv_affectation_code: Literal["10", "20", "30"]
    tax_rate: Rate
    line_subtotal: Money
    line_tax: Money
    line_total: Money


class TotalsIn(BaseModel):
    subtotal: Money
    tax_total: Money
    discount_total: Money = Decimal("0.00")
    total: Money


class PaymentIn(BaseModel):
    id: UUID
    method: PaymentMethod
    amount: Money
    tendered: Money | None = None
    reference: str | None = Field(default=None, max_length=64)


class SalePayload(BaseModel):
    id: UUID
    establishment_id: UUID | None = None
    customer_id: UUID | None = None
    local_number: str = Field(pattern=r"^D[0-9]{3}-[0-9]{6,}$")
    mode: Literal["quick", "guided", "voice"] = "quick"
    items: list[ItemIn] = Field(min_length=1, max_length=500)
    totals: TotalsIn
    payments: list[PaymentIn] = Field(default_factory=list, max_length=10)
    notes: str | None = Field(default=None, max_length=500)

    @model_validator(mode="after")
    def _unique_lines(self) -> "SalePayload":
        if len({i.line_no for i in self.items}) != len(self.items):
            raise ValueError("números de línea repetidos")
        if len({i.id for i in self.items}) != len(self.items):
            raise ValueError("ids de línea repetidos")
        return self


def _mismatch(detail: str) -> AppError:
    return AppError(
        code="sale.totals_mismatch",
        title="Los totales de la venta no cuadran",
        status=422,
        detail=detail,
        user_message="Hubo un problema al calcular el total. Vuelve a abrir la venta.",
    )


async def complete_sale(session: AsyncSession, ctx: OpContext, payload: dict[str, Any]) -> dict[str, Any]:
    data = SalePayload.model_validate(payload)

    existing = await session.get(Sale, data.id)
    if existing is not None:
        # Misma venta reenviada con otro op_id (reinstalación o defecto del cliente): idempotente por id.
        return {"sale_id": str(existing.id), "already_applied": True}

    prefix = f"D{ctx.device_code:03d}-"
    if not data.local_number.startswith(prefix):
        raise AppError(
            code="sale.local_number_invalid",
            title="Número local de otro dispositivo",
            status=422,
            detail=f"se esperaba el prefijo {prefix}",
        )

    computed: list[LineAmounts] = []
    variants: dict[UUID, ProductVariant] = {}
    for item in sorted(data.items, key=lambda i: i.line_no):
        line = compute_line(item.quantity, item.unit_price, item.tax_rate, item.discount)
        sent = (item.line_subtotal, item.line_tax, item.line_total)
        if sent != (line.subtotal, line.tax, line.total):
            raise _mismatch(
                f"línea {item.line_no}: enviado {sent}, calculado {(line.subtotal, line.tax, line.total)}"
            )
        computed.append(line)
        variant = await session.get(ProductVariant, item.variant_id)
        if variant is None:
            raise AppError(
                code="catalog.unknown_variant",
                title="Producto desconocido",
                status=422,
                detail=f"variante {item.variant_id} (¿el producto aún no se sincronizó?)",
            )
        variants[item.variant_id] = variant
        if item.unit_price != variant.sale_price and "sale.price_drift" not in ctx.warnings:
            ctx.warnings.append("sale.price_drift")

    head = sum_lines(computed)
    sent_head = (data.totals.subtotal, data.totals.tax_total, data.totals.total)
    if sent_head != (head.subtotal, head.tax, head.total):
        raise _mismatch(
            f"cabecera: enviado {sent_head}, suma de líneas {(head.subtotal, head.tax, head.total)}"
        )

    paid = sum((p.amount for p in data.payments), Decimal("0.00"))
    if paid > head.total:
        raise AppError(code="payment.exceeds_total", title="Los cobros superan el total", status=422)
    for p in data.payments:
        if p.amount <= 0:
            raise AppError(code="validation.invalid", title="Cobro con importe no positivo", status=422)
        if p.tendered is not None and (p.method != "cash" or p.tendered < p.amount):
            raise AppError(code="payment.tendered_invalid", title="Efectivo entregado inválido", status=422)
    if data.customer_id is not None and await session.get(Customer, data.customer_id) is None:
        raise AppError(code="customer.unknown", title="Cliente desconocido", status=422)
    if paid < head.total and data.customer_id is None:
        raise AppError(
            code="payment.customer_required",
            title="Venta al fiado sin cliente",
            status=422,
            user_message="Para vender al fiado elige o registra al cliente.",
        )

    establishment = data.establishment_id or await inventory.main_establishment(session, ctx.business_id)
    sale = Sale(
        id=data.id,
        business_id=ctx.business_id,
        establishment_id=establishment,
        device_id=ctx.device_id,
        customer_id=data.customer_id,
        local_number=data.local_number,
        mode=data.mode,
        status="completed",
        occurred_at=ctx.occurred_at,
        subtotal=head.subtotal,
        tax_total=head.tax,
        discount_total=sum((i.discount for i in data.items), Decimal("0.00")),
        total=head.total,
        notes=data.notes,
        created_by=ctx.user_id,
        op_id=ctx.op_id,
    )
    session.add(sale)
    await session.flush()
    for item in data.items:
        variant = variants[item.variant_id]
        session.add(
            SaleItem(
                id=item.id,
                business_id=ctx.business_id,
                sale_id=sale.id,
                variant_id=item.variant_id,
                line_no=item.line_no,
                description_snapshot=item.description,
                quantity=item.quantity,
                unit_price=item.unit_price,
                discount=item.discount,
                igv_affectation_code=item.igv_affectation_code,
                tax_rate=item.tax_rate,
                line_subtotal=item.line_subtotal,
                line_tax=item.line_tax,
                line_total=item.line_total,
                unit_cost_snapshot=variant.avg_cost,
            )
        )
    for p in data.payments:
        session.add(
            Payment(
                id=p.id,
                business_id=ctx.business_id,
                establishment_id=establishment,
                sale_id=sale.id,
                customer_id=data.customer_id,
                device_id=ctx.device_id,
                method=p.method,
                amount=p.amount,
                tendered=p.tendered,
                reference=p.reference,
                received_at=ctx.occurred_at,
                recorded_by=ctx.user_id,
                op_id=ctx.op_id,
            )
        )
    await session.flush()

    tracked = set(
        (
            await session.scalars(
                select(ProductVariant.id)
                .join(Product, Product.id == ProductVariant.product_id)
                .where(ProductVariant.id.in_(list(variants)), Product.tracks_stock)
            )
        ).all()
    )
    for item in data.items:
        if item.variant_id in tracked:
            await inventory.record_movement(
                session,
                ctx,
                movement_id_=inventory.movement_id(item.id, "sale"),
                establishment_id=establishment,
                variant_id=item.variant_id,
                movement_type="sale",
                quantity=-item.quantity,
                source_type="sale_item",
                source_id=item.id,
                unit_cost=variants[item.variant_id].avg_cost,
            )
    await record_change(session, ctx, "sale", sale.id)
    return {
        "sale_id": str(sale.id),
        "total": str(head.total),
        "paid": str(paid),
        "balance_due": str(head.total - paid),
    }


async def sale_view(session: AsyncSession, sale_id: UUID, include_costs: bool) -> dict[str, Any] | None:
    sale = await session.get(Sale, sale_id)
    if sale is None:
        return None
    items = (
        await session.scalars(select(SaleItem).where(SaleItem.sale_id == sale_id).order_by(SaleItem.line_no))
    ).all()
    payments = (await session.scalars(select(Payment).where(Payment.sale_id == sale_id))).all()

    def iso(d: datetime | None) -> str | None:
        return d.isoformat() if d else None

    return {
        "id": str(sale.id),
        "local_number": sale.local_number,
        "device_id": str(sale.device_id),
        "customer_id": str(sale.customer_id) if sale.customer_id else None,
        "status": sale.status,
        "mode": sale.mode,
        "occurred_at": iso(sale.occurred_at),
        "subtotal": str(sale.subtotal),
        "tax_total": str(sale.tax_total),
        "total": str(sale.total),
        "voided_at": iso(sale.voided_at),
        "items": [
            {
                "id": str(i.id),
                "line_no": i.line_no,
                "variant_id": str(i.variant_id),
                "description": i.description_snapshot,
                "quantity": str(i.quantity),
                "unit_price": str(i.unit_price),
                "discount": str(i.discount),
                "line_total": str(i.line_total),
                **({"unit_cost": str(i.unit_cost_snapshot)} if include_costs else {}),
            }
            for i in items
        ],
        "payments": [
            {"id": str(p.id), "method": p.method, "amount": str(p.amount), "status": p.status, "kind": p.kind}
            for p in payments
        ],
    }
