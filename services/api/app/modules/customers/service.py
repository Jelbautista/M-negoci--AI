"""Clientes (módulo I): ``customer.upsert``. El saldo del fiado se calcula en ventas (hechos)."""

from decimal import Decimal
from typing import Any, Literal
from uuid import UUID

from pydantic import BaseModel, Field, model_validator
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.errors import AppError
from app.core.money_types import Money
from app.core.oplog import OpContext, record_change
from app.modules.customers.models import Customer

DOC_PATTERNS = {"DNI": r"^[0-9]{8}$", "RUC": r"^[0-9]{11}$"}


class CustomerPayload(BaseModel):
    id: UUID
    name: str = Field(min_length=1, max_length=200)
    doc_type: Literal["DNI", "RUC", "CE", "PASAPORTE", "NONE"] = "NONE"
    doc_number: str | None = Field(default=None, max_length=20)
    phone: str | None = Field(default=None, pattern=r"^\+?[0-9 ]{6,16}$")
    credit_limit: Money | None = None

    @model_validator(mode="after")
    def _doc(self) -> "CustomerPayload":
        import re

        if self.doc_type == "NONE":
            self.doc_number = None
        elif not self.doc_number:
            raise ValueError("falta el número de documento")
        elif self.doc_type in DOC_PATTERNS and not re.match(DOC_PATTERNS[self.doc_type], self.doc_number):
            raise ValueError(f"{self.doc_type} con formato inválido")
        if self.credit_limit is not None and self.credit_limit < Decimal(0):
            raise ValueError("el límite de crédito no puede ser negativo")
        return self


async def upsert_customer(session: AsyncSession, ctx: OpContext, payload: dict[str, Any]) -> dict[str, Any]:
    """Alta o edición de cliente. Un documento ya registrado en otro cliente se rechaza indicando cuál
    es, para que el celular use ese cliente (la fusión automática E7 queda pendiente)."""
    data = CustomerPayload.model_validate(payload)
    if data.doc_number:
        other = await session.scalar(
            select(Customer.id).where(
                Customer.doc_type == data.doc_type,
                Customer.doc_number == data.doc_number,
                Customer.archived_at.is_(None),
                Customer.id != data.id,
            )
        )
        if other is not None:
            raise AppError(
                code="customer.duplicate_doc",
                title="Ese documento ya es de otro cliente",
                status=409,
                user_message="Ese cliente ya existe. Búscalo por su nombre o documento.",
                extra={"customer_id": str(other)},
            )
    customer = await session.get(Customer, data.id, with_for_update=True)
    if customer is None:
        customer = Customer(id=data.id, business_id=ctx.business_id, name=data.name.strip())
        session.add(customer)
    else:
        customer.name = data.name.strip()
        customer.version += 1
    customer.doc_type = data.doc_type
    customer.doc_number = data.doc_number
    customer.phone = data.phone
    if data.credit_limit is not None:
        customer.credit_limit = data.credit_limit
    await session.flush()
    await record_change(session, ctx, "customer", customer.id, version=customer.version)
    return {"customer_id": str(customer.id), "version": customer.version}


async def exists(session: AsyncSession, customer_id: UUID) -> bool:
    return await session.get(Customer, customer_id) is not None
