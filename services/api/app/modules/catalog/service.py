"""Catálogo (módulo D): ``product.upsert`` con resolución de conflictos por campo (SYNC_STRATEGY §5.4).

* Sin conflicto (``base_version`` igual a la versión del servidor): se aplica todo.
* Con conflicto:
  - **precio**: prevalece el rol de mayor rango (dueño > administrador > vendedor); a igual rango,
    el ``occurred_at`` más reciente;
  - **demás campos**: prevalece el ``occurred_at`` más reciente.
  Lo descartado se registra en auditoría y se devuelve como aviso al dispositivo.
"""

from datetime import datetime
from decimal import Decimal
from typing import Any
from uuid import UUID

from pydantic import BaseModel, Field
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.errors import AppError
from app.core.money_types import Quantity, UnitPrice
from app.core.oplog import OpContext, record_change
from app.modules.audit import service as audit
from app.modules.catalog.models import Product, ProductVariant
from app.modules.inventory import service as inventory

PRODUCT_FIELDS = ("name", "category_id", "unit_code", "igv_affectation_code", "tracks_stock", "is_favorite")


class ProductIn(BaseModel):
    id: UUID
    name: str | None = Field(default=None, min_length=1, max_length=160)
    category_id: UUID | None = None
    unit_code: str | None = Field(default=None, pattern=r"^[A-Z0-9]{2,3}$")
    igv_affectation_code: str | None = Field(default=None, pattern=r"^(10|20|30)$")
    tracks_stock: bool | None = None
    is_favorite: bool | None = None


class VariantIn(BaseModel):
    id: UUID
    name: str | None = Field(default=None, max_length=80)
    barcode: str | None = Field(default=None, pattern=r"^[0-9A-Za-z\-\.]{4,64}$")
    sku: str | None = Field(default=None, max_length=64)
    sale_price: UnitPrice | None = None
    min_stock: Quantity | None = None
    is_default: bool = False


class ProductUpsertPayload(BaseModel):
    product: ProductIn
    variants: list[VariantIn] = Field(default_factory=list, max_length=200)
    base_version: int | None = Field(default=None, ge=1)
    initial_stock: Quantity | None = Field(
        default=None, description="Solo al crear; para la variante por defecto"
    )


def _newer(a: datetime | None, b: datetime) -> bool:
    """¿El cambio entrante (b) es al menos tan reciente como el aplicado (a)?"""
    return a is None or b >= a


async def upsert_product(session: AsyncSession, ctx: OpContext, payload: dict[str, Any]) -> dict[str, Any]:
    data = ProductUpsertPayload.model_validate(payload)
    product = await session.get(Product, data.product.id, with_for_update=True)
    if product is None:
        return await _create(session, ctx, data)
    return await _update(session, ctx, data, product)


async def _check_barcode(session: AsyncSession, ctx: OpContext, variant: VariantIn) -> None:
    if not variant.barcode:
        return
    other = await session.scalar(
        select(ProductVariant.id).where(
            ProductVariant.business_id == ctx.business_id,
            ProductVariant.barcode == variant.barcode,
            ProductVariant.archived_at.is_(None),
            ProductVariant.id != variant.id,
        )
    )
    if other is not None:
        raise AppError(
            code="catalog.barcode_in_use",
            title="Ese código de barras ya es de otro producto",
            status=409,
            user_message="Ese código de barras ya está registrado en otro producto.",
            extra={"variant_id": str(other)},
        )


async def _create(session: AsyncSession, ctx: OpContext, data: ProductUpsertPayload) -> dict[str, Any]:
    if data.base_version is not None:
        raise AppError(code="catalog.unknown_product", title="Producto inexistente", status=422)
    if not data.product.name:
        raise AppError(code="validation.invalid", title="El producto necesita nombre", status=422)
    if not data.variants:
        raise AppError(code="validation.invalid", title="El producto necesita al menos un precio", status=422)
    defaults = [v for v in data.variants if v.is_default] or [data.variants[0]]
    if len(defaults) > 1:
        raise AppError(
            code="validation.invalid", title="Solo una variante puede ser la principal", status=422
        )
    product = Product(
        id=data.product.id,
        business_id=ctx.business_id,
        name=data.product.name.strip(),
        category_id=data.product.category_id,
        changed_at=ctx.occurred_at,
    )
    for name in ("unit_code", "igv_affectation_code", "tracks_stock", "is_favorite"):
        value = getattr(data.product, name)
        if value is not None:
            setattr(product, name, value)
    session.add(product)
    await session.flush()
    for v in data.variants:
        if v.sale_price is None:
            raise AppError(code="validation.invalid", title="Cada variante necesita precio", status=422)
        await _check_barcode(session, ctx, v)
        session.add(
            ProductVariant(
                id=v.id,
                business_id=ctx.business_id,
                product_id=product.id,
                name=v.name,
                barcode=v.barcode,
                sku=v.sku,
                sale_price=v.sale_price,
                min_stock=v.min_stock,
                is_default=v is defaults[0],
                price_changed_at=ctx.occurred_at,
                price_changed_rank=ctx.role_rank,
            )
        )
    await session.flush()
    if data.initial_stock and data.initial_stock != 0 and product.tracks_stock:
        await inventory.record_movement(
            session,
            ctx,
            movement_id_=inventory.movement_id(ctx.op_id, "initial"),
            establishment_id=await inventory.main_establishment(session, ctx.business_id),
            variant_id=defaults[0].id,
            movement_type="initial",
            quantity=data.initial_stock,
            reason="stock inicial",
        )
    await record_change(session, ctx, "product", product.id, version=1)
    return {"product_id": str(product.id), "version": 1, "created": True}


async def _update(
    session: AsyncSession, ctx: OpContext, data: ProductUpsertPayload, product: Product
) -> dict[str, Any]:
    conflict = data.base_version is not None and data.base_version != product.version
    discarded: list[str] = []
    for name in PRODUCT_FIELDS:
        incoming = getattr(data.product, name)
        if incoming is None or incoming == getattr(product, name):
            continue
        if not conflict or _newer(product.changed_at, ctx.occurred_at):
            setattr(product, name, incoming.strip() if isinstance(incoming, str) else incoming)
        else:
            discarded.append(name)
    for v in data.variants:
        variant = await session.get(ProductVariant, v.id, with_for_update=True)
        if variant is None:
            if v.sale_price is None:
                raise AppError(
                    code="validation.invalid", title="La variante nueva necesita precio", status=422
                )
            await _check_barcode(session, ctx, v)
            session.add(
                ProductVariant(
                    id=v.id,
                    business_id=ctx.business_id,
                    product_id=product.id,
                    name=v.name,
                    barcode=v.barcode,
                    sku=v.sku,
                    sale_price=v.sale_price,
                    min_stock=v.min_stock,
                    is_default=False,
                    price_changed_at=ctx.occurred_at,
                    price_changed_rank=ctx.role_rank,
                )
            )
            continue
        if variant.product_id != product.id:
            raise AppError(
                code="validation.invalid", title="La variante pertenece a otro producto", status=422
            )
        if v.barcode is not None and v.barcode != variant.barcode:
            await _check_barcode(session, ctx, v)
            variant.barcode = v.barcode
        if v.min_stock is not None:
            variant.min_stock = v.min_stock
        if v.name is not None:
            variant.name = v.name
        if v.sale_price is not None and v.sale_price != variant.sale_price:
            if _price_wins(conflict, variant, ctx):
                before = str(variant.sale_price)
                variant.sale_price = v.sale_price
                variant.price_changed_at = ctx.occurred_at
                variant.price_changed_rank = ctx.role_rank
                await audit.record(
                    session,
                    action="catalog.price_changed",
                    actor_user_id=ctx.user_id,
                    actor_device_id=ctx.device_id,
                    business_id=ctx.business_id,
                    entity_type="product_variant",
                    entity_id=variant.id,
                    before={"sale_price": before},
                    after={"sale_price": str(v.sale_price)},
                )
            else:
                discarded.append(f"sale_price:{v.id}")
        variant.version += 1
    if discarded:
        ctx.warnings.append("catalog.conflict_discarded")
        await audit.record(
            session,
            action="catalog.change_discarded",
            actor_type="system",
            actor_user_id=ctx.user_id,
            actor_device_id=ctx.device_id,
            business_id=ctx.business_id,
            entity_type="product",
            entity_id=product.id,
            after={
                "discarded": discarded,
                "base_version": data.base_version,
                "server_version": product.version,
            },
            reason="conflicto de edición concurrente (SYNC_STRATEGY §5.4)",
        )
    product.version += 1
    if product.changed_at is None or ctx.occurred_at > product.changed_at:
        product.changed_at = ctx.occurred_at
    await session.flush()
    await record_change(session, ctx, "product", product.id, version=product.version)
    return {"product_id": str(product.id), "version": product.version, "discarded": discarded}


def _price_wins(conflict: bool, variant: ProductVariant, ctx: OpContext) -> bool:
    if not conflict:
        return True
    current_rank = variant.price_changed_rank or 1
    if ctx.role_rank != current_rank:
        return ctx.role_rank > current_rank
    return _newer(variant.price_changed_at, ctx.occurred_at)


async def product_view(session: AsyncSession, product_id: UUID, include_costs: bool) -> dict[str, Any] | None:
    product = await session.get(Product, product_id)
    if product is None:
        return None
    variants = (
        await session.scalars(select(ProductVariant).where(ProductVariant.product_id == product_id))
    ).all()
    return {
        "id": str(product.id),
        "name": product.name,
        "category_id": str(product.category_id) if product.category_id else None,
        "unit_code": product.unit_code,
        "igv_affectation_code": product.igv_affectation_code,
        "tracks_stock": product.tracks_stock,
        "is_favorite": product.is_favorite,
        "version": product.version,
        "archived": product.archived_at is not None,
        "variants": [
            {
                "id": str(v.id),
                "name": v.name,
                "barcode": v.barcode,
                "sku": v.sku,
                "sale_price": str(v.sale_price),
                "min_stock": str(v.min_stock) if v.min_stock is not None else None,
                "is_default": v.is_default,
                "archived": v.archived_at is not None,
                **({"avg_cost": str(v.avg_cost)} if include_costs else {}),
            }
            for v in variants
        ],
    }


def unit_cost_of(variant: ProductVariant) -> Decimal:
    return variant.avg_cost
