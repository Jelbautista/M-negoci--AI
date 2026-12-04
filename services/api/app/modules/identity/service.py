"""Casos de uso de identidad (módulo A): OTP, tokens, sesión y perfil.

Las funciones que deben *persistir* un efecto aunque la petición falle (contar un intento fallido de
OTP, revocar una familia de tokens reutilizada) devuelven el error en el resultado en lugar de
lanzarlo: la capa HTTP confirma la transacción y recién entonces responde con el error.
"""

from dataclasses import dataclass
from datetime import UTC, datetime, timedelta
from uuid import UUID, uuid5

from sqlalchemy import func, select, text, update
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.config import get_settings
from app.core.errors import AppError
from app.core.ids import uuid7
from app.core.security import constant_time_equals, keyed_hash, new_opaque_token, new_otp_code
from app.modules.audit import service as audit
from app.modules.identity.models import OtpChallenge, RefreshToken, User
from app.modules.identity.otp import get_otp_sender
from app.modules.identity.tokens import Principal, issue_access_token

NEW_USER_NAME = "Nuevo usuario"
# Espacio de nombres para el id del dispositivo dentro de un negocio: uuid5(instalación, negocio).
DEVICE_NAMESPACE = UUID("6f1d3c2e-4b5a-5c8d-9e0f-a1b2c3d4e5f6")


def business_device_id(install_id: UUID, business_id: UUID) -> UUID:
    """Una instalación de la app registrada en un negocio tiene un id determinista (DATABASE_DESIGN)."""
    return uuid5(DEVICE_NAMESPACE, f"{install_id}:{business_id}")


@dataclass(frozen=True, slots=True)
class TokenPair:
    access_token: str
    refresh_token: str
    expires_in: int
    business_id: UUID | None


@dataclass(frozen=True, slots=True)
class VerifyResult:
    tokens: TokenPair | None = None
    user: User | None = None
    is_new_user: bool = False
    error: AppError | None = None


def _now() -> datetime:
    return datetime.now(UTC)


def _otp_hash(phone: str, code: str) -> str:
    return keyed_hash(get_settings().secret_key, "otp", phone, code)


def refresh_hash(raw: str) -> str:
    return keyed_hash(get_settings().secret_key, "refresh", raw)


async def request_otp(session: AsyncSession, phone: str, channel: str, ip: str | None) -> int:
    """Crea un código y lo envía. Devuelve los segundos de validez."""
    s = get_settings()
    since = _now() - timedelta(minutes=s.otp_window_minutes)
    by_phone = await session.scalar(
        select(func.count())
        .select_from(OtpChallenge)
        .where(OtpChallenge.phone_e164 == phone, OtpChallenge.created_at >= since)
    )
    by_ip = 0
    if ip:
        by_ip = (
            await session.scalar(
                select(func.count())
                .select_from(OtpChallenge)
                .where(OtpChallenge.request_ip == ip, OtpChallenge.created_at >= since)
            )
            or 0
        )
    if (by_phone or 0) >= s.otp_max_per_phone or by_ip >= s.otp_max_per_ip:
        raise AppError(
            code="auth.otp_rate_limited",
            title="Demasiados códigos solicitados",
            status=429,
            user_message="Pediste muchos códigos. Espera unos minutos.",
            extra={"retry_after_seconds": s.otp_window_minutes * 60},
        )
    code = new_otp_code()
    session.add(
        OtpChallenge(
            phone_e164=phone,
            channel=channel,
            code_hash=_otp_hash(phone, code),
            max_attempts=s.otp_max_attempts,
            expires_at=_now() + timedelta(seconds=s.otp_ttl_seconds),
            request_ip=ip,
        )
    )
    await session.flush()
    await get_otp_sender().send(phone, code, channel)
    return s.otp_ttl_seconds


async def issue_tokens(
    session: AsyncSession,
    *,
    user_id: UUID,
    install_id: UUID,
    business_id: UUID | None,
    family_id: UUID | None = None,
) -> TokenPair:
    s = get_settings()
    family = family_id or uuid7()
    raw = new_opaque_token()
    session.add(
        RefreshToken(
            family_id=family,
            user_id=user_id,
            device_id=install_id,
            business_id=business_id,
            token_hash=refresh_hash(raw),
            expires_at=_now() + timedelta(days=s.refresh_token_ttl_days),
        )
    )
    await session.flush()
    access = issue_access_token(
        Principal(user_id=user_id, device_id=install_id, family_id=family, business_id=business_id)
    )
    return TokenPair(
        access_token=access,
        refresh_token=raw,
        expires_in=s.access_token_ttl_seconds,
        business_id=business_id,
    )


async def verify_otp(
    session: AsyncSession, phone: str, code: str, install_id: UUID, ip: str | None, request_id: str | None
) -> VerifyResult:
    challenge = await session.scalar(
        select(OtpChallenge)
        .where(
            OtpChallenge.phone_e164 == phone,
            OtpChallenge.consumed_at.is_(None),
            OtpChallenge.expires_at > _now(),
        )
        .order_by(OtpChallenge.created_at.desc())
        .limit(1)
        .with_for_update()
    )
    if challenge is None:
        return VerifyResult(
            error=AppError(
                code="auth.otp_expired",
                title="Código vencido o inexistente",
                status=400,
                user_message="El código venció. Pide uno nuevo.",
            )
        )
    if challenge.attempts >= challenge.max_attempts:
        return VerifyResult(
            error=AppError(
                code="auth.otp_too_many_attempts",
                title="Demasiados intentos",
                status=429,
                user_message="Ingresaste el código mal varias veces. Pide uno nuevo.",
            )
        )
    challenge.attempts += 1
    if not constant_time_equals(challenge.code_hash, _otp_hash(phone, code)):
        await session.flush()
        remaining = challenge.max_attempts - challenge.attempts
        return VerifyResult(
            error=AppError(
                code="auth.otp_invalid",
                title="Código incorrecto",
                status=400,
                user_message="El código no es correcto. Revisa el mensaje e inténtalo de nuevo.",
                extra={"attempts_remaining": remaining},
            )
        )
    challenge.consumed_at = _now()

    user = await session.scalar(select(User).where(User.phone_e164 == phone, User.deleted_at.is_(None)))
    is_new = user is None
    if user is None:
        user = User(phone_e164=phone, full_name=NEW_USER_NAME, phone_verified_at=_now())
        session.add(user)
        await session.flush()
        await audit.record(
            session,
            action="user.registered",
            actor_user_id=user.id,
            entity_type="user",
            entity_id=user.id,
            ip=ip,
            request_id=request_id,
        )
    else:
        if user.status != "active":
            return VerifyResult(
                error=AppError(
                    code="auth.user_locked",
                    title="Usuario bloqueado",
                    status=403,
                    user_message="Tu usuario está bloqueado. Escribe a soporte.",
                )
            )
        user.phone_verified_at = _now()
    tokens = await issue_tokens(session, user_id=user.id, install_id=install_id, business_id=None)
    return VerifyResult(tokens=tokens, user=user, is_new_user=is_new)


@dataclass(frozen=True, slots=True)
class RefreshResult:
    tokens: TokenPair | None = None
    error: AppError | None = None


def _unauthorized(code: str, title: str) -> AppError:
    return AppError(code=code, title=title, status=401, user_message="Vuelve a ingresar con tu celular.")


async def revoke_family(session: AsyncSession, family_id: UUID, reason: str) -> None:
    await session.execute(
        update(RefreshToken)
        .where(RefreshToken.family_id == family_id, RefreshToken.revoked_at.is_(None))
        .values(revoked_at=_now(), revoke_reason=reason)
    )


async def rotate_refresh(session: AsyncSession, raw: str, request_id: str | None) -> RefreshResult:
    token = await session.scalar(
        select(RefreshToken).where(RefreshToken.token_hash == refresh_hash(raw)).with_for_update()
    )
    if token is None:
        return RefreshResult(error=_unauthorized("auth.refresh_invalid", "Token de refresco inválido"))
    if token.revoked_at is not None:
        return RefreshResult(error=_unauthorized("auth.refresh_revoked", "Sesión cerrada"))
    if token.used_at is not None:
        # Reutilización de un token ya rotado: posible robo. Se revoca toda la familia.
        await revoke_family(session, token.family_id, "reuse_detected")
        await audit.record(
            session,
            action="auth.refresh_reused",
            actor_type="system",
            actor_user_id=token.user_id,
            business_id=token.business_id,
            entity_type="refresh_family",
            entity_id=token.family_id,
            request_id=request_id,
        )
        return RefreshResult(error=_unauthorized("auth.refresh_reused", "Token de refresco reutilizado"))
    if token.expires_at <= _now():
        return RefreshResult(error=_unauthorized("auth.refresh_expired", "Sesión vencida"))
    if token.business_id is not None and not await device_is_active(
        session, token.business_id, token.device_id
    ):
        await revoke_family(session, token.family_id, "device_revoked")
        return RefreshResult(
            error=AppError(
                code="sync.device_revoked",
                title="Dispositivo desconectado",
                status=403,
                user_message="Este celular fue desconectado del negocio.",
            )
        )
    token.used_at = _now()
    tokens = await issue_tokens(
        session,
        user_id=token.user_id,
        install_id=token.device_id,
        business_id=token.business_id,
        family_id=token.family_id,
    )
    return RefreshResult(tokens=tokens)


async def device_is_active(session: AsyncSession, business_id: UUID, install_id: UUID) -> bool:
    """Consulta el estado del dispositivo dentro del contexto RLS del negocio."""
    await session.execute(select(func.set_config("app.business_id", str(business_id), True)))
    status = await session.scalar(
        text("SELECT status FROM devices WHERE id = :id"),
        {"id": business_device_id(install_id, business_id)},
    )
    return bool(status == "active")


@dataclass(frozen=True, slots=True)
class MembershipView:
    membership_id: UUID
    business_id: UUID
    business_name: str
    business_status: str
    role_code: str
    permissions: list[str]
    status: str
    has_pin: bool


async def memberships_of(session: AsyncSession, user_id: UUID) -> list[MembershipView]:
    rows = await session.execute(text("SELECT * FROM user_memberships(:uid)"), {"uid": user_id})
    return [
        MembershipView(
            membership_id=r.membership_id,
            business_id=r.business_id,
            business_name=r.business_name,
            business_status=r.business_status,
            role_code=r.role_code,
            permissions=list(r.permissions),
            status=r.membership_status,
            has_pin=r.has_pin,
        )
        for r in rows
    ]


async def get_user(session: AsyncSession, user_id: UUID) -> User:
    user = await session.get(User, user_id)
    if user is None or user.deleted_at is not None:
        raise AppError(code="auth.required", title="Usuario no encontrado", status=401)
    return user
