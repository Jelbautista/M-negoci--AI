"""Inventario (módulo F): el kardex es la única forma de cambiar el stock (DATABASE_DESIGN §5)."""

from datetime import datetime, timedelta
from decimal import Decimal
from typing import Any, Literal
from uuid import UUID, uuid5

from pydantic import AwareDatetime, BaseModel, Field
from sqlalchemy import func, select, text
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.errors import AppError
from app.core.money_types import Quantity
from app.core.oplog import OpContext, record_change
from app.modules.businesses.models import Establishment
from app.modules.inventory.models import InventoryMovement, StockLevel

MOVEMENT_NAMESPACE = UUID("2b0c8a64-9a5e-5d7f-8c1e-3f4a5b6c7d8e")


def movement_id(source_id: UUID, kind: str) -> UUID:
    """Id determinista: el dispositivo y el servidor calculan el mismo (sin duplicados al sincronizar)."""
    return uuid5(MOVEMENT_NAMESPACE, f"{source_id}:{kind}")


async def main_establishment(session: AsyncSession, business_id: UUID) -> UUID:
    est = await session.scalar(
        select(Establishment.id).where(Establishment.business_id == business_id, Establishment.is_main)
    )
    if est is None:
        raise AppError(
            code="business.no_establishment", title="El negocio no tiene local principal", status=409
        )
    return est


async def record_movement(
    session: AsyncSession,
    ctx: OpContext,
    *,
    movement_id_: UUID,
    establishment_id: UUID,
    variant_id: UUID,
    movement_type: str,
    quantity: Decimal,
    source_type: str | None = None,
    source_id: UUID | None = None,
    reason: str | None = None,
    unit_cost: Decimal | None = None,
    occurred_at: datetime | None = None,
) -> Decimal:
    """Inserta el movimiento (el trigger actualiza ``stock_levels``) y devuelve el stock resultante."""
    session.add(
        InventoryMovement(
            id=movement_id_,
            business_id=ctx.business_id,
            establishment_id=establishment_id,
            variant_id=variant_id,
            movement_type=movement_type,
            quantity=quantity,
            unit_cost=unit_cost,
            source_type=source_type,
            source_id=source_id,
            reason=reason,
            occurred_at=occurred_at or ctx.occurred_at,
            device_id=ctx.device_id,
            created_by=ctx.user_id,
            op_id=ctx.op_id,
        )
    )
    await session.flush()
    level = await session.scalar(
        select(StockLevel.quantity).where(
            StockLevel.business_id == ctx.business_id,
            StockLevel.establishment_id == establishment_id,
            StockLevel.variant_id == variant_id,
        )
    )
    stock = level if level is not None else Decimal(0)
    await record_change(session, ctx, "stock_level", variant_id)
    if stock < 0 and "stock.negative" not in ctx.warnings:
        ctx.warnings.append("stock.negative")
    return stock


ADJUST_REASONS = ("damaged", "expired", "gift", "mistake", "theft", "other")


class AdjustPayload(BaseModel):
    id: UUID = Field(description="Id del movimiento (generado en el celular)")
    variant_id: UUID
    establishment_id: UUID | None = None
    quantity: Quantity = Field(description="Delta con signo: + entra, - sale")
    reason: Literal["damaged", "expired", "gift", "mistake", "theft", "other"]
    note: str | None = Field(default=None, max_length=300)


async def adjust(session: AsyncSession, ctx: OpContext, payload: dict[str, Any]) -> dict[str, Any]:
    """``inventory.adjust``: delta conmutativo con motivo (SYNC_STRATEGY §5.3)."""
    data = AdjustPayload.model_validate(payload)
    if data.quantity == 0:
        raise AppError(code="inventory.zero_quantity", title="La cantidad no puede ser cero", status=422)
    if await session.get(InventoryMovement, data.id) is not None:
        return {"movement_id": str(data.id), "already_applied": True}
    # SQL directa: el inventario no depende del módulo de catálogo (capas de import-linter).
    tracks = await session.scalar(
        text(
            "SELECT p.tracks_stock FROM product_variants v JOIN products p ON p.id = v.product_id"
            " WHERE v.id = :v"
        ),
        {"v": data.variant_id},
    )
    if tracks is None:
        raise AppError(code="catalog.unknown_variant", title="Producto desconocido", status=422)
    if not tracks:
        raise AppError(
            code="inventory.product_not_tracked", title="Este producto no controla stock", status=422
        )
    est = data.establishment_id or await main_establishment(session, ctx.business_id)
    reason = data.reason if not data.note else f"{data.reason}: {data.note}"
    stock = await record_movement(
        session,
        ctx,
        movement_id_=data.id,
        establishment_id=est,
        variant_id=data.variant_id,
        movement_type="adjustment",
        quantity=data.quantity,
        source_type="adjustment",
        source_id=data.id,
        reason=reason,
    )
    return {"movement_id": str(data.id), "stock": str(stock)}


async def stock_view(session: AsyncSession, variant_id: UUID) -> list[dict[str, Any]]:
    rows = await session.execute(select(StockLevel).where(StockLevel.variant_id == variant_id))
    return [
        {
            "variant_id": str(level.variant_id),
            "establishment_id": str(level.establishment_id),
            "quantity": str(level.quantity),
            "last_movement_at": level.last_movement_at.isoformat() if level.last_movement_at else None,
        }
        for level in rows.scalars()
    ]


# ------------------------------------------------------------------------------------- conteo (F)

COUNT_REVIEW_WINDOW_MINUTES = 10


class CountPayload(BaseModel):
    id: UUID = Field(description="Id del conteo (generado en el celular)")
    variant_id: UUID
    establishment_id: UUID | None = None
    counted: Quantity
    counted_at: AwareDatetime


async def count(session: AsyncSession, ctx: OpContext, payload: dict[str, Any]) -> dict[str, Any]:
    """``inventory.count`` (SYNC_STRATEGY §5.3): "conté X a la hora T".

    delta = contado − stock del servidor considerando solo movimientos con ``occurred_at ≤ T``. Los
    movimientos posteriores (p. ej. una venta de otro celular dos minutos después) quedan encima. Si
    otro dispositivo movió ese producto cerca de T, se avisa ``inventory.count_needs_review``.
    """
    data = CountPayload.model_validate(payload)
    if data.counted < 0:
        raise AppError(code="validation.invalid", title="El conteo no puede ser negativo", status=422)
    if await session.get(InventoryMovement, data.id) is not None:
        return {"count_id": str(data.id), "already_applied": True}
    tracks = await session.scalar(
        text(
            "SELECT p.tracks_stock FROM product_variants v JOIN products p ON p.id = v.product_id"
            " WHERE v.id = :v"
        ),
        {"v": data.variant_id},
    )
    if tracks is None:
        raise AppError(code="catalog.unknown_variant", title="Producto desconocido", status=422)
    if not tracks:
        raise AppError(
            code="inventory.product_not_tracked", title="Este producto no controla stock", status=422
        )
    est = data.establishment_id or await main_establishment(session, ctx.business_id)
    at_count = await session.scalar(
        select(func.coalesce(func.sum(InventoryMovement.quantity), 0)).where(
            InventoryMovement.establishment_id == est,
            InventoryMovement.variant_id == data.variant_id,
            InventoryMovement.occurred_at <= data.counted_at,
        )
    )
    system_qty = Decimal(at_count or 0)
    delta = data.counted - system_qty
    window = timedelta(minutes=COUNT_REVIEW_WINDOW_MINUTES)
    concurrent = await session.scalar(
        select(func.count())
        .select_from(InventoryMovement)
        .where(
            InventoryMovement.variant_id == data.variant_id,
            InventoryMovement.establishment_id == est,
            InventoryMovement.occurred_at.between(data.counted_at - window, data.counted_at + window),
            InventoryMovement.device_id.is_distinct_from(ctx.device_id),
        )
    )
    if concurrent:
        ctx.warnings.append("inventory.count_needs_review")
    stock_after: Decimal | None = None
    if delta != 0:
        stock_after = await record_movement(
            session,
            ctx,
            movement_id_=data.id,
            establishment_id=est,
            variant_id=data.variant_id,
            movement_type="count",
            quantity=delta,
            source_type="count",
            source_id=data.id,
            reason=f"conteo: contado {data.counted}, sistema {system_qty}",
            occurred_at=data.counted_at,
        )
    return {
        "count_id": str(data.id),
        "system_quantity": str(system_qty),
        "counted": str(data.counted),
        "delta": str(delta),
        **({"stock": str(stock_after)} if stock_after is not None else {}),
    }
