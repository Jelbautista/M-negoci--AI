"""Contratos HTTP del módulo de negocios (API_CONTRACTS §3)."""

from datetime import datetime
from itertools import pairwise
from typing import Literal
from uuid import UUID

from pydantic import BaseModel, Field, field_validator

from app.modules.identity.schemas import DeviceIn, TokensOut

TaxRegime = Literal["NRUS", "RER", "RMT", "GENERAL", "UNKNOWN"]


class BusinessCreateIn(BaseModel):
    id: UUID | None = Field(default=None, description="Id generado en el celular (idempotencia)")
    name: str = Field(min_length=1, max_length=200, examples=["Bodega Rosita"])
    business_type: str = Field(pattern=r"^[a-z_]{3,40}$", examples=["bodega"])
    tax_regime: TaxRegime = "UNKNOWN"
    device: DeviceIn


class BusinessOut(BaseModel):
    id: UUID
    name: str
    business_type: str
    tax_regime: str
    ruc: str | None
    status: str


class DeviceOut(BaseModel):
    id: UUID
    device_code: int
    name: str
    platform: str
    status: str
    revoked_at: datetime | None = None
    last_seen_at: datetime | None = None


class BusinessSessionOut(BaseModel):
    business: BusinessOut
    device: DeviceOut
    tokens: TokensOut
    role_code: str


class SwitchBusinessIn(BaseModel):
    business_id: UUID
    device: DeviceIn


class InvitationIn(BaseModel):
    role_code: Literal["admin", "cashier", "accountant"]


class InvitationOut(BaseModel):
    code: str = Field(description="Código de 8 caracteres para compartir por WhatsApp")
    role_code: str
    expires_at: datetime


class AcceptInvitationIn(BaseModel):
    code: str = Field(min_length=8, max_length=12)


class AcceptInvitationOut(BaseModel):
    business_id: UUID
    role_code: str


class MemberOut(BaseModel):
    membership_id: UUID
    user_id: UUID
    full_name: str
    role_code: str
    status: str


class ReasonIn(BaseModel):
    reason: str | None = Field(default=None, max_length=300)


class PinIn(BaseModel):
    pin: str = Field(pattern=r"^[0-9]{4,6}$")

    @field_validator("pin")
    @classmethod
    def _not_trivial(cls, value: str) -> str:
        digits = [int(c) for c in value]
        steps = {b - a for a, b in pairwise(digits)}
        if len(set(digits)) == 1 or steps in ({1}, {-1}):
            raise ValueError("el PIN es muy fácil de adivinar (evita 1111 o 1234)")
        return value
