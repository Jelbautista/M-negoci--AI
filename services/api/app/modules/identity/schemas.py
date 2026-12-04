"""Contratos HTTP del módulo de identidad (API_CONTRACTS §2)."""

from typing import Literal
from uuid import UUID

from pydantic import BaseModel, Field

PHONE_PATTERN = r"^\+[1-9][0-9]{7,14}$"


class DeviceIn(BaseModel):
    id: UUID = Field(description="Id de la instalación de la app (uuid generado en el celular)")
    name: str = Field(min_length=1, max_length=60)
    platform: Literal["android", "ios", "web"] = "android"
    app_version: str | None = Field(default=None, max_length=40)


class OtpRequestIn(BaseModel):
    phone_e164: str = Field(pattern=PHONE_PATTERN, examples=["+51987654321"])
    channel: Literal["sms", "whatsapp"] = "whatsapp"


class OtpRequestOut(BaseModel):
    expires_in_seconds: int


class VerifyIn(BaseModel):
    phone_e164: str = Field(pattern=PHONE_PATTERN)
    code: str = Field(pattern=r"^[0-9]{6}$")
    device: DeviceIn


class TokensOut(BaseModel):
    access_token: str
    refresh_token: str
    token_type: Literal["bearer"] = "bearer"  # noqa: S105 (tipo de token, no un secreto)
    expires_in: int
    business_id: UUID | None


class UserOut(BaseModel):
    id: UUID
    full_name: str
    phone_e164: str


class VerifyOut(BaseModel):
    tokens: TokensOut
    user: UserOut
    is_new_user: bool


class RefreshIn(BaseModel):
    refresh_token: str = Field(min_length=20, max_length=200)


class MembershipOut(BaseModel):
    membership_id: UUID
    business_id: UUID
    business_name: str
    role_code: str
    permissions: list[str]
    status: str
    has_pin: bool


class MeOut(BaseModel):
    user: UserOut
    active_business_id: UUID | None
    memberships: list[MembershipOut]


class ProfileIn(BaseModel):
    full_name: str = Field(min_length=1, max_length=120)
