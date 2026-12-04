"""Casos de uso del módulo B: negocio, dispositivos, invitaciones, miembros y PIN."""

from dataclasses import dataclass
from datetime import UTC, datetime, timedelta
from uuid import UUID

from sqlalchemy import func, select, text, update
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.config import get_settings
from app.core.errors import AppError
from app.core.security import hash_pin, keyed_hash, new_invitation_code, normalize_invitation_code
from app.modules.audit import service as audit
from app.modules.businesses.models import Business, BusinessInvitation, Device, Establishment, Membership
from app.modules.identity import service as identity
from app.modules.identity.models import RefreshToken, Role, User

INVITABLE_ROLES = ("admin", "cashier", "accountant")
MAX_DEVICE_CODE = 999


def _now() -> datetime:
    return datetime.now(UTC)


async def set_business_context(session: AsyncSession, business_id: UUID) -> None:
    await session.execute(select(func.set_config("app.business_id", str(business_id), True)))


async def system_role(session: AsyncSession, code: str) -> Role:
    role = await session.scalar(select(Role).where(Role.code == code, Role.business_id.is_(None)))
    if role is None:
        raise AppError(code="validation.invalid", title=f"Rol desconocido: {code}", status=422)
    return role


@dataclass(frozen=True, slots=True)
class DeviceInfo:
    install_id: UUID
    name: str
    platform: str
    app_version: str | None


async def register_device(
    session: AsyncSession, business_id: UUID, user_id: UUID, info: DeviceInfo, request_id: str | None
) -> Device:
    """Registra la instalación en el negocio (idempotente). Requiere contexto RLS del negocio."""
    device_id = identity.business_device_id(info.install_id, business_id)
    device = await session.get(Device, device_id)
    if device is not None:
        if device.status != "active":
            raise AppError(
                code="sync.device_revoked",
                title="Dispositivo desconectado",
                status=403,
                user_message=(
                    "Este celular fue desconectado del negocio. Pide al dueño que te vuelva a invitar."
                ),
            )
        device.app_version = info.app_version
        device.last_seen_at = _now()
        return device
    # Bloqueo transaccional por negocio: serializa la asignación de device_code.
    await session.execute(
        text("SELECT pg_advisory_xact_lock(hashtext('device_code:' || :bid))"), {"bid": str(business_id)}
    )
    last = await session.scalar(select(func.max(Device.device_code)).where(Device.business_id == business_id))
    code = (last or 0) + 1
    if code > MAX_DEVICE_CODE:
        raise AppError(code="business.device_limit", title="Límite de dispositivos alcanzado", status=409)
    device = Device(
        id=device_id,
        business_id=business_id,
        registered_by=user_id,
        device_code=code,
        name=info.name,
        platform=info.platform,
        app_version=info.app_version,
        last_seen_at=_now(),
    )
    session.add(device)
    await session.flush()
    await audit.record(
        session,
        action="device.registered",
        actor_user_id=user_id,
        business_id=business_id,
        entity_type="device",
        entity_id=device.id,
        after={"device_code": code, "name": info.name, "platform": info.platform},
        request_id=request_id,
    )
    return device


@dataclass(frozen=True, slots=True)
class BusinessCreated:
    business: Business
    establishment_id: UUID
    membership_id: UUID
    device: Device
    tokens: identity.TokenPair
    created: bool


async def create_business(
    session: AsyncSession,
    *,
    user_id: UUID,
    business_id: UUID | None,
    legal_name: str,
    business_type: str,
    tax_regime: str,
    device: DeviceInfo,
    request_id: str | None,
) -> BusinessCreated:
    """Crea negocio + local principal + membresía de dueño + dispositivo. Idempotente por ``business_id``."""
    if business_id is not None:
        existing = await session.get(Business, business_id)
        if existing is not None:
            if existing.created_by != user_id:
                raise AppError(code="business.id_conflict", title="Ese id de negocio ya existe", status=409)
            await set_business_context(session, existing.id)
            est = await session.scalar(
                select(Establishment.id).where(
                    Establishment.business_id == existing.id, Establishment.is_main
                )
            )
            membership = await session.scalar(
                select(Membership).where(Membership.business_id == existing.id, Membership.user_id == user_id)
            )
            if est is None or membership is None:  # se crean juntos: no debería ocurrir
                raise AppError(code="internal.inconsistent", title="Negocio incompleto", status=500)
            dev = await register_device(session, existing.id, user_id, device, request_id)
            tokens = await identity.issue_tokens(
                session, user_id=user_id, install_id=device.install_id, business_id=existing.id
            )
            return BusinessCreated(existing, est, membership.id, dev, tokens, created=False)

    business = Business(
        legal_name=legal_name.strip(), business_type=business_type, tax_regime=tax_regime, created_by=user_id
    )
    if business_id is not None:
        business.id = business_id
    session.add(business)
    await session.flush()
    await set_business_context(session, business.id)
    establishment = Establishment(business_id=business.id, name="Principal", is_main=True)
    owner = await system_role(session, "owner")
    membership = Membership(business_id=business.id, user_id=user_id, role_id=owner.id, status="active")
    session.add_all([establishment, membership])
    await session.flush()
    await audit.record(
        session,
        action="business.created",
        actor_user_id=user_id,
        business_id=business.id,
        entity_type="business",
        entity_id=business.id,
        after={"legal_name": business.legal_name, "business_type": business_type, "tax_regime": tax_regime},
        request_id=request_id,
    )
    dev = await register_device(session, business.id, user_id, device, request_id)
    tokens = await identity.issue_tokens(
        session, user_id=user_id, install_id=device.install_id, business_id=business.id
    )
    return BusinessCreated(business, establishment.id, membership.id, dev, tokens, created=True)


async def switch_business(
    session: AsyncSession,
    *,
    user_id: UUID,
    current_family: UUID,
    business_id: UUID,
    device: DeviceInfo,
    request_id: str | None,
) -> tuple[Device, identity.TokenPair]:
    memberships = await identity.memberships_of(session, user_id)
    membership = next((m for m in memberships if m.business_id == business_id), None)
    if membership is None or membership.status != "active" or membership.business_status == "closed":
        raise AppError(code="authz.forbidden", title="No eres miembro activo de ese negocio", status=403)
    await set_business_context(session, business_id)
    dev = await register_device(session, business_id, user_id, device, request_id)
    # La sesión anterior de este dispositivo se cierra: un dispositivo opera un negocio a la vez.
    await identity.revoke_family(session, current_family, "switch_business")
    tokens = await identity.issue_tokens(
        session, user_id=user_id, install_id=device.install_id, business_id=business_id
    )
    return dev, tokens


def _invitation_hash(code: str) -> str:
    return keyed_hash(get_settings().secret_key, "invitation", normalize_invitation_code(code))


async def create_invitation(
    session: AsyncSession, *, business_id: UUID, invited_by: UUID, role_code: str, request_id: str | None
) -> tuple[str, BusinessInvitation]:
    if role_code not in INVITABLE_ROLES:
        raise AppError(
            code="members.role_not_invitable",
            title="Ese rol no se puede asignar por invitación",
            status=422,
            user_message="Para pasar la propiedad del negocio usa la opción de transferir.",
        )
    role = await system_role(session, role_code)
    code = new_invitation_code()
    invitation = BusinessInvitation(
        business_id=business_id,
        role_id=role.id,
        code_hash=_invitation_hash(code),
        invited_by=invited_by,
        expires_at=_now() + timedelta(days=get_settings().invitation_ttl_days),
    )
    session.add(invitation)
    await session.flush()
    await audit.record(
        session,
        action="member.invited",
        actor_user_id=invited_by,
        business_id=business_id,
        entity_type="invitation",
        entity_id=invitation.id,
        after={"role_code": role_code},
        request_id=request_id,
    )
    return code, invitation


async def accept_invitation(
    session: AsyncSession, *, user_id: UUID, code: str, request_id: str | None
) -> tuple[UUID, str]:
    row = (
        await session.execute(text("SELECT * FROM find_open_invitation(:h)"), {"h": _invitation_hash(code)})
    ).first()
    if row is None:
        raise AppError(
            code="members.invitation_invalid",
            title="Invitación inválida o vencida",
            status=404,
            user_message="El código no es válido o ya venció. Pide uno nuevo.",
        )
    business_id: UUID = row.business_id
    await set_business_context(session, business_id)
    role = await session.get(Role, row.role_id)
    assert role is not None  # noqa: S101 (FK)
    membership = await session.scalar(
        select(Membership).where(Membership.business_id == business_id, Membership.user_id == user_id)
    )
    if membership is not None and membership.status == "active":
        raise AppError(code="members.already_member", title="Ya eres miembro de este negocio", status=409)
    if membership is None:
        membership = Membership(business_id=business_id, user_id=user_id, role_id=role.id, status="active")
        session.add(membership)
    else:
        membership.role_id = role.id
        membership.status = "active"
        membership.pin_hash = None
    invitation = await session.get(BusinessInvitation, row.invitation_id, with_for_update=True)
    assert invitation is not None  # noqa: S101
    if invitation.accepted_at is not None:
        raise AppError(code="members.invitation_invalid", title="Invitación ya usada", status=404)
    invitation.accepted_by = user_id
    invitation.accepted_at = _now()
    await session.flush()
    await audit.record(
        session,
        action="member.joined",
        actor_user_id=user_id,
        business_id=business_id,
        entity_type="membership",
        entity_id=membership.id,
        after={"role_code": role.code},
        request_id=request_id,
    )
    return business_id, role.code


@dataclass(frozen=True, slots=True)
class MemberView:
    membership_id: UUID
    user_id: UUID
    full_name: str
    role_code: str
    status: str


async def list_members(session: AsyncSession, business_id: UUID) -> list[MemberView]:
    rows = await session.execute(
        select(Membership.id, Membership.user_id, User.full_name, Role.code, Membership.status)
        .join(User, User.id == Membership.user_id)
        .join(Role, Role.id == Membership.role_id)
        .where(Membership.business_id == business_id)
        .order_by(Membership.created_at)
    )
    return [MemberView(*r) for r in rows]


async def revoke_member(
    session: AsyncSession,
    *,
    business_id: UUID,
    actor_id: UUID,
    membership_id: UUID,
    reason: str | None,
    request_id: str | None,
) -> None:
    membership = await session.get(Membership, membership_id, with_for_update=True)
    if membership is None or membership.business_id != business_id:
        raise AppError(code="not_found", title="Miembro no encontrado", status=404)
    if membership.status == "revoked":
        return
    role = await session.get(Role, membership.role_id)
    if role is not None and role.code == "owner":
        owners = await session.scalar(
            select(func.count())
            .select_from(Membership)
            .join(Role, Role.id == Membership.role_id)
            .where(Membership.business_id == business_id, Membership.status == "active", Role.code == "owner")
        )
        if (owners or 0) <= 1:
            raise AppError(
                code="members.last_owner",
                title="No se puede quitar al último dueño",
                status=409,
                user_message="El negocio necesita al menos un dueño.",
            )
    membership.status = "revoked"
    # Sus sesiones en este negocio se cierran.
    await session.execute(
        update(RefreshToken)
        .where(
            RefreshToken.user_id == membership.user_id,
            RefreshToken.business_id == business_id,
            RefreshToken.revoked_at.is_(None),
        )
        .values(revoked_at=_now(), revoke_reason="membership_revoked")
    )
    await audit.record(
        session,
        action="member.revoked",
        actor_user_id=actor_id,
        business_id=business_id,
        entity_type="membership",
        entity_id=membership.id,
        reason=reason,
        request_id=request_id,
    )


async def list_devices(session: AsyncSession, business_id: UUID) -> list[Device]:
    return list(
        (
            await session.scalars(
                select(Device).where(Device.business_id == business_id).order_by(Device.device_code)
            )
        ).all()
    )


async def revoke_device(
    session: AsyncSession,
    *,
    business_id: UUID,
    actor_id: UUID,
    device_id: UUID,
    reason: str | None,
    request_id: str | None,
) -> Device:
    device = await session.get(Device, device_id, with_for_update=True)
    if device is None or device.business_id != business_id:
        raise AppError(code="not_found", title="Dispositivo no encontrado", status=404)
    if device.status != "revoked":
        device.status = "revoked"
        device.revoked_at = _now()
        await audit.record(
            session,
            action="device.revoked",
            actor_user_id=actor_id,
            business_id=business_id,
            entity_type="device",
            entity_id=device.id,
            reason=reason,
            request_id=request_id,
        )
    return device


async def set_pin(
    session: AsyncSession,
    *,
    business_id: UUID,
    membership_id: UUID,
    user_id: UUID,
    pin: str,
    request_id: str | None,
) -> None:
    membership = await session.get(Membership, membership_id, with_for_update=True)
    if membership is None or membership.business_id != business_id:
        raise AppError(code="not_found", title="Membresía no encontrada", status=404)
    membership.pin_hash = hash_pin(pin)
    await audit.record(
        session,
        action="membership.pin_set",
        actor_user_id=user_id,
        business_id=business_id,
        entity_type="membership",
        entity_id=membership.id,
        request_id=request_id,
    )


async def get_business(session: AsyncSession, business_id: UUID) -> Business:
    business = await session.get(Business, business_id)
    if business is None:
        raise AppError(code="not_found", title="Negocio no encontrado", status=404)
    return business
