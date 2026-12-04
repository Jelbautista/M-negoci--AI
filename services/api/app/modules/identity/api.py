"""Endpoints de identidad: /v1/auth/* y /v1/me."""

from typing import Annotated

from fastapi import APIRouter, Depends, Request, Response, status

from app.api.deps import authenticated, client_ip, public, request_id
from app.core.db import platform_transaction
from app.core.errors import AppError
from app.modules.audit import service as audit
from app.modules.identity import service
from app.modules.identity.schemas import (
    MembershipOut,
    MeOut,
    OtpRequestIn,
    OtpRequestOut,
    ProfileIn,
    RefreshIn,
    TokensOut,
    UserOut,
    VerifyIn,
    VerifyOut,
)
from app.modules.identity.tokens import Principal

router = APIRouter(prefix="/v1", tags=["identidad"])


def tokens_out(pair: service.TokenPair) -> TokensOut:
    return TokensOut(
        access_token=pair.access_token,
        refresh_token=pair.refresh_token,
        expires_in=pair.expires_in,
        business_id=pair.business_id,
    )


@router.post(
    "/auth/otp",
    response_model=OtpRequestOut,
    status_code=status.HTTP_202_ACCEPTED,
    dependencies=[Depends(public)],
    summary="Solicita un código de verificación",
)
async def request_otp(body: OtpRequestIn, request: Request) -> OtpRequestOut:
    async with platform_transaction() as session:
        ttl = await service.request_otp(session, body.phone_e164, body.channel, client_ip(request))
    return OtpRequestOut(expires_in_seconds=ttl)


@router.post(
    "/auth/verify",
    response_model=VerifyOut,
    dependencies=[Depends(public)],
    summary="Verifica el código y abre sesión en este dispositivo",
)
async def verify(body: VerifyIn, request: Request) -> VerifyOut:
    async with platform_transaction() as session:
        result = await service.verify_otp(
            session, body.phone_e164, body.code, body.device.id, client_ip(request), request_id(request)
        )
    # La transacción ya se confirmó: los intentos fallidos quedan contados.
    if result.error is not None:
        raise result.error
    if result.tokens is None or result.user is None:  # el servicio siempre devuelve uno de los dos
        raise AppError(code="internal.inconsistent", title="Respuesta de verificación incompleta", status=500)
    return VerifyOut(
        tokens=tokens_out(result.tokens),
        user=UserOut(id=result.user.id, full_name=result.user.full_name, phone_e164=result.user.phone_e164),
        is_new_user=result.is_new_user,
    )


@router.post(
    "/auth/refresh",
    response_model=TokensOut,
    dependencies=[Depends(public)],
    summary="Rota el token de refresco",
)
async def refresh(body: RefreshIn, request: Request) -> TokensOut:
    async with platform_transaction() as session:
        result = await service.rotate_refresh(session, body.refresh_token, request_id(request))
    if result.error is not None:
        raise result.error
    assert result.tokens is not None  # noqa: S101
    return tokens_out(result.tokens)


@router.post(
    "/auth/logout", status_code=status.HTTP_204_NO_CONTENT, summary="Cierra la sesión de este dispositivo"
)
async def logout(principal: Annotated[Principal, Depends(authenticated)], request: Request) -> Response:
    async with platform_transaction() as session:
        await service.revoke_family(session, principal.family_id, "logout")
        await audit.record(
            session,
            action="auth.logout",
            actor_user_id=principal.user_id,
            business_id=principal.business_id,
            request_id=request_id(request),
        )
    return Response(status_code=status.HTTP_204_NO_CONTENT)


async def _me(principal: Principal) -> MeOut:
    async with platform_transaction() as session:
        user = await service.get_user(session, principal.user_id)
        memberships = await service.memberships_of(session, principal.user_id)
    return MeOut(
        user=UserOut(id=user.id, full_name=user.full_name, phone_e164=user.phone_e164),
        active_business_id=principal.business_id,
        memberships=[
            MembershipOut(
                membership_id=m.membership_id,
                business_id=m.business_id,
                business_name=m.business_name,
                role_code=m.role_code,
                permissions=m.permissions,
                status=m.status,
                has_pin=m.has_pin,
            )
            for m in memberships
            if m.business_status != "closed"
        ],
    )


@router.get("/me", response_model=MeOut, summary="Usuario, negocios y permisos")
async def me(principal: Annotated[Principal, Depends(authenticated)]) -> MeOut:
    return await _me(principal)


@router.patch("/me", response_model=MeOut, summary="Actualiza el nombre del usuario")
async def update_me(
    body: ProfileIn, principal: Annotated[Principal, Depends(authenticated)], request: Request
) -> MeOut:
    async with platform_transaction() as session:
        user = await service.get_user(session, principal.user_id)
        before = {"full_name": user.full_name}
        user.full_name = body.full_name.strip()
        await audit.record(
            session,
            action="user.profile_updated",
            actor_user_id=user.id,
            entity_type="user",
            entity_id=user.id,
            before=before,
            after={"full_name": user.full_name},
            request_id=request_id(request),
        )
    return await _me(principal)
