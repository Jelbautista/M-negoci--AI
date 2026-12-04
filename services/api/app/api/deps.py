"""Acceso por endpoint (ADR-005, MODULE_SPECS §0).

Todo endpoint declara exactamente uno de estos accesos, y una prueba recorre el router para
verificarlo (``tests/test_authz_routes.py``):

* ``Depends(public)``: sin autenticación (salud, solicitar/verificar código, refrescar).
* ``Depends(authenticated)``: usuario autenticado, sin negocio activo obligatorio.
* ``Depends(requires("permiso"))``: miembro activo del negocio del token, con ese permiso,
  desde un dispositivo no revocado. ``requires(None)`` exige solo ser miembro activo.
"""

from collections.abc import Awaitable, Callable
from dataclasses import dataclass
from typing import Annotated, Any
from uuid import UUID

from fastapi import Depends, Request
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer

from app.core.db import platform_transaction
from app.core.errors import AppError
from app.modules.identity import service as identity
from app.modules.identity.permissions import has_permission
from app.modules.identity.tokens import InvalidToken, Principal, decode_access_token

_bearer = HTTPBearer(auto_error=False, description="Token de acceso (JWT) de /v1/auth/verify")


def _mark(fn: Callable[..., Any], access: str) -> Callable[..., Any]:
    fn.__access__ = access  # type: ignore[attr-defined]
    return fn


async def _public() -> None:
    return None


public = _mark(_public, "public")


async def _authenticated(
    creds: Annotated[HTTPAuthorizationCredentials | None, Depends(_bearer)],
) -> Principal:
    if creds is None or creds.scheme.lower() != "bearer":
        raise AppError(code="auth.required", title="Se requiere autenticación", status=401)
    try:
        return decode_access_token(creds.credentials)
    except InvalidToken as exc:
        raise AppError(
            code="auth.token_invalid",
            title="Token inválido o vencido",
            status=401,
            user_message="Tu sesión venció. Vuelve a ingresar.",
        ) from exc


authenticated = _mark(_authenticated, "authenticated")


@dataclass(frozen=True, slots=True)
class BusinessContext:
    principal: Principal
    business_id: UUID
    membership_id: UUID
    role_code: str
    permissions: tuple[str, ...]

    @property
    def user_id(self) -> UUID:
        return self.principal.user_id


def requires(permission: str | None) -> Callable[..., Awaitable[BusinessContext]]:
    async def dependency(principal: Annotated[Principal, Depends(authenticated)]) -> BusinessContext:
        if principal.business_id is None:
            raise AppError(
                code="business.not_selected",
                title="No hay un negocio activo",
                status=409,
                user_message="Elige o crea tu negocio primero.",
            )
        async with platform_transaction() as session:
            memberships = await identity.memberships_of(session, principal.user_id)
            membership = next((m for m in memberships if m.business_id == principal.business_id), None)
            if membership is None or membership.status != "active":
                raise AppError(
                    code="authz.forbidden", title="No eres miembro activo de este negocio", status=403
                )
            if membership.business_status == "closed":
                raise AppError(code="business.closed", title="Negocio cerrado", status=403)
            if not await identity.device_is_active(session, principal.business_id, principal.device_id):
                raise AppError(
                    code="sync.device_revoked",
                    title="Dispositivo desconectado",
                    status=403,
                    user_message="Este celular fue desconectado del negocio.",
                )
        if permission is not None and not has_permission(membership.permissions, permission):
            raise AppError(
                code="authz.forbidden",
                title="Permiso insuficiente",
                status=403,
                user_message="Tu usuario no tiene permiso para esto. Pídeselo al dueño.",
                extra={"required_permission": permission},
            )
        return BusinessContext(
            principal=principal,
            business_id=principal.business_id,
            membership_id=membership.membership_id,
            role_code=membership.role_code,
            permissions=tuple(membership.permissions),
        )

    return _mark(dependency, f"permission:{permission or 'member'}")


def client_ip(request: Request) -> str | None:
    return request.client.host if request.client else None


def request_id(request: Request) -> str | None:
    value = getattr(request.state, "request_id", None)
    return value if isinstance(value, str) else None
