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
from sqlalchemy import case, func, select, text
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.errors import AppError
from app.core.money import LineAmounts, compute_line, sum_lines
from app.core.money_types import Money, Quantity, Rate, UnitPrice
from app.core.oplog import OpContext, record_change
from app.core.security import verify_pin
from app.modules.audit import service as audit
from app.modules.businesses.models import Membership
from app.modules.catalog.models import Product, ProductVariant
from app.modules.customers.models import Customer
from app.modules.identity.models import Role
from app.modules.identity.permissions import has_permission
from app.modules.inventory import service as inventory
from app.modules.sales.models import CashSession, Payment, Sale, SaleItem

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
    cash_session = await open_cash_session(session, ctx.device_id)
    sale = Sale(
        id=data.id,
        business_id=ctx.business_id,
        establishment_id=establishment,
        device_id=ctx.device_id,
        cash_session_id=cash_session,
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
                cash_session_id=cash_session,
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


# ------------------------------------------------------------------------------------ caja abierta


async def open_cash_session(session: AsyncSession, device_id: UUID) -> UUID | None:
    """Caja abierta del dispositivo (a lo sumo una, por índice único). ``None`` si no usa caja."""
    return await session.scalar(
        select(CashSession.id).where(CashSession.device_id == device_id, CashSession.status == "open")
    )


# ------------------------------------------------------------------------------------ fiado (I/H)


async def customer_balance(session: AsyncSession, customer_id: UUID) -> Decimal:
    """Saldo del fiado = Σ ventas no anuladas del cliente − Σ cobros confirmados del cliente.

    Se calcula siempre a partir de los hechos; nunca se guarda como valor editable (MODULE_SPECS I).
    """
    sold = await session.scalar(
        select(func.coalesce(func.sum(Sale.total), 0)).where(
            Sale.customer_id == customer_id, Sale.status == "completed"
        )
    )
    paid = await session.scalar(
        select(
            func.coalesce(
                func.sum(case((Payment.kind == "payment", Payment.amount), else_=-Payment.amount)),
                0,
            )
        ).where(Payment.customer_id == customer_id, Payment.status == "confirmed")
    )
    return Decimal(sold or 0) - Decimal(paid or 0)


class PaymentRecordPayload(BaseModel):
    id: UUID
    customer_id: UUID
    method: PaymentMethod
    amount: Money
    tendered: Money | None = None
    reference: str | None = Field(default=None, max_length=64)


async def record_payment(session: AsyncSession, ctx: OpContext, payload: dict[str, Any]) -> dict[str, Any]:
    """``payment.record``: abono a la cuenta de un cliente (US-I-02)."""
    data = PaymentRecordPayload.model_validate(payload)
    if await session.get(Payment, data.id) is not None:
        return {"payment_id": str(data.id), "already_applied": True}
    if data.amount <= 0:
        raise AppError(code="validation.invalid", title="El abono debe ser mayor que cero", status=422)
    if data.tendered is not None and (data.method != "cash" or data.tendered < data.amount):
        raise AppError(code="payment.tendered_invalid", title="Efectivo entregado inválido", status=422)
    customer = await session.get(Customer, data.customer_id, with_for_update=True)
    if customer is None:
        raise AppError(code="customer.unknown", title="Cliente desconocido", status=422)
    balance = await customer_balance(session, data.customer_id)
    if data.amount > balance:
        raise AppError(
            code="payment.exceeds_balance",
            title="El abono supera la deuda",
            status=422,
            user_message=f"El cliente debe S/ {balance}. El abono no puede ser mayor.",
            extra={"balance": str(balance)},
        )
    session.add(
        Payment(
            id=data.id,
            business_id=ctx.business_id,
            establishment_id=await inventory.main_establishment(session, ctx.business_id),
            customer_id=data.customer_id,
            cash_session_id=await open_cash_session(session, ctx.device_id),
            device_id=ctx.device_id,
            method=data.method,
            amount=data.amount,
            tendered=data.tendered,
            reference=data.reference,
            received_at=ctx.occurred_at,
            recorded_by=ctx.user_id,
            op_id=ctx.op_id,
        )
    )
    await session.flush()
    await record_change(session, ctx, "customer", data.customer_id)
    return {"payment_id": str(data.id), "balance": str(balance - data.amount)}


class VoidPayload(BaseModel):
    id: UUID
    reason: str = Field(min_length=3, max_length=300)


async def void_payment(session: AsyncSession, ctx: OpContext, payload: dict[str, Any]) -> dict[str, Any]:
    """``payment.void``: anula un cobro con motivo (compensación auditable, ADR-008)."""
    data = VoidPayload.model_validate(payload)
    payment = await session.get(Payment, data.id, with_for_update=True)
    if payment is None:
        raise AppError(code="payment.unknown", title="Cobro desconocido", status=422)
    if payment.status == "voided":
        return {"payment_id": str(payment.id), "already_voided": True}
    payment.status = "voided"
    payment.void_reason = data.reason
    await audit.record(
        session,
        action="payment.void",
        actor_user_id=ctx.user_id,
        actor_device_id=ctx.device_id,
        business_id=ctx.business_id,
        entity_type="payment",
        entity_id=payment.id,
        before={"status": "confirmed", "amount": str(payment.amount)},
        after={"status": "voided"},
        reason=data.reason,
    )
    if payment.customer_id is not None:
        await record_change(session, ctx, "customer", payment.customer_id)
    if payment.sale_id is not None:
        await record_change(session, ctx, "sale", payment.sale_id)
    return {"payment_id": str(payment.id), "voided": True}


# ---------------------------------------------------------------------------------- anulación (G)


class Authorization(BaseModel):
    user_id: UUID | None = None  # opcional: el celular de la vendedora no siempre conoce al autorizante
    pin: str = Field(pattern=r"^[0-9]{4,6}$")


PIN_MAX_FAILURES = 5
PIN_WINDOW_MINUTES = 15


class SaleVoidPayload(BaseModel):
    id: UUID
    reason: str = Field(min_length=3, max_length=300)
    authorization: Authorization | None = None


async def _authorizer(session: AsyncSession, ctx: OpContext, auth: Authorization | None) -> UUID:
    """Quién autoriza la anulación: el propio actor si tiene ``sales.void``; si no, otro miembro con
    ``sales.void`` que dio su PIN en el celular (US-G-04). El PIN se verifica aquí contra su hash."""
    if has_permission(ctx.permissions, "sales.void"):
        return ctx.user_id
    if auth is None:
        raise AppError(
            code="sale.void_requires_authorization",
            title="La anulación necesita el PIN del dueño o del administrador",
            status=403,
            user_message="Pide al dueño que ingrese su PIN para anular.",
        )
    # Bloqueo contra adivinar PIN: 5 rechazos por PIN en 15 minutos desde este celular (TH-23).
    failures = await session.scalar(
        text(
            "SELECT count(*) FROM sync_events WHERE device_id = :d AND error_code = 'sale.void_pin_invalid'"
            " AND received_at > now() - make_interval(mins => :m)"
        ),
        {"d": ctx.device_id, "m": PIN_WINDOW_MINUTES},
    )
    if (failures or 0) >= PIN_MAX_FAILURES:
        raise AppError(
            code="sale.void_pin_locked",
            title="Demasiados PIN incorrectos",
            status=429,
            user_message="Se ingresó mal el PIN varias veces. Espera 15 minutos.",
        )
    query = (
        select(Membership.user_id, Membership.pin_hash, Role.permissions)
        .join(Role, Role.id == Membership.role_id)
        .where(Membership.business_id == ctx.business_id, Membership.status == "active")
    )
    if auth.user_id is not None:
        query = query.where(Membership.user_id == auth.user_id)
    candidates = [
        r for r in (await session.execute(query)).all() if has_permission(r.permissions, "sales.void")
    ]
    if auth.user_id is not None and not candidates:
        raise AppError(
            code="sale.void_unauthorized", title="Esa persona no puede autorizar anulaciones", status=403
        )
    for candidate in candidates:
        if candidate.pin_hash is not None and verify_pin(auth.pin, candidate.pin_hash):
            authorizer: UUID = candidate.user_id
            return authorizer
    raise AppError(
        code="sale.void_pin_invalid",
        title="PIN de autorización incorrecto",
        status=403,
        user_message="El PIN no es correcto.",
    )


async def void_sale(session: AsyncSession, ctx: OpContext, payload: dict[str, Any]) -> dict[str, Any]:
    """``sale.void``: anulación con motivo y compensación (ADR-008): la venta pasa a ``voided``,
    sus cobros se anulan y el stock se devuelve con movimientos ``sale_void`` deterministas."""
    data = SaleVoidPayload.model_validate(payload)
    sale = await session.get(Sale, data.id, with_for_update=True)
    if sale is None:
        raise AppError(code="sale.unknown", title="Venta desconocida", status=422)
    if sale.status == "voided":
        return {"sale_id": str(sale.id), "already_voided": True}
    # PENDIENTE (Fase 4): si la venta tiene comprobante aceptado -> billing.credit_note_required.
    authorized_by = await _authorizer(session, ctx, data.authorization)

    sale.status = "voided"
    sale.voided_at = ctx.occurred_at
    sale.voided_by = ctx.user_id
    sale.void_authorized_by = authorized_by
    sale.void_reason = data.reason
    refunded = Decimal("0.00")
    for payment in (
        await session.scalars(
            select(Payment).where(Payment.sale_id == sale.id, Payment.status == "confirmed")
        )
    ).all():
        payment.status = "voided"
        payment.void_reason = "venta anulada"
        refunded += payment.amount
    items = (await session.scalars(select(SaleItem).where(SaleItem.sale_id == sale.id))).all()
    tracked = set(
        (
            await session.scalars(
                select(ProductVariant.id)
                .join(Product, Product.id == ProductVariant.product_id)
                .where(ProductVariant.id.in_([i.variant_id for i in items]), Product.tracks_stock)
            )
        ).all()
    )
    for item in items:
        if item.variant_id in tracked:
            await inventory.record_movement(
                session,
                ctx,
                movement_id_=inventory.movement_id(item.id, "sale_void"),
                establishment_id=sale.establishment_id,
                variant_id=item.variant_id,
                movement_type="sale_void",
                quantity=item.quantity,
                source_type="sale_item",
                source_id=item.id,
                reason=data.reason,
                unit_cost=item.unit_cost_snapshot,
            )
    await session.flush()
    await audit.record(
        session,
        action="sale.void",
        actor_user_id=ctx.user_id,
        actor_device_id=ctx.device_id,
        business_id=ctx.business_id,
        entity_type="sale",
        entity_id=sale.id,
        before={"status": "completed", "total": str(sale.total)},
        after={"status": "voided", "authorized_by": str(authorized_by)},
        reason=data.reason,
    )
    await record_change(session, ctx, "sale", sale.id)
    if sale.customer_id is not None:
        await record_change(session, ctx, "customer", sale.customer_id)
    return {"sale_id": str(sale.id), "voided": True, "refund_due": str(refunded)}


async def customer_view(session: AsyncSession, customer_id: UUID) -> dict[str, Any] | None:
    customer = await session.get(Customer, customer_id)
    if customer is None:
        return None
    return {
        "id": str(customer.id),
        "name": customer.name,
        "doc_type": customer.doc_type,
        "doc_number": customer.doc_number,
        "phone": customer.phone,
        "credit_limit": str(customer.credit_limit) if customer.credit_limit is not None else None,
        "archived": customer.archived_at is not None,
        "balance": str(await customer_balance(session, customer_id)),
    }
