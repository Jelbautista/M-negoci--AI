"""Endpoints de negocios, sesión por negocio, miembros, invitaciones, dispositivos y PIN."""

from typing import Annotated
from uuid import UUID

from fastapi import APIRouter, Depends, Request, Response, status

from app.api.deps import BusinessContext, authenticated, request_id, requires
from app.core.db import platform_transaction, tenant_transaction
from app.modules.businesses import service
from app.modules.businesses.models import Business, Device
from app.modules.businesses.schemas import (
    AcceptInvitationIn,
    AcceptInvitationOut,
    BusinessCreateIn,
    BusinessOut,
    BusinessSessionOut,
    DeviceOut,
    InvitationIn,
    InvitationOut,
    MemberOut,
    PinIn,
    ReasonIn,
    SwitchBusinessIn,
)
from app.modules.identity import service as identity
from app.modules.identity.api import tokens_out
from app.modules.identity.schemas import DeviceIn
from app.modules.identity.tokens import Principal

router = APIRouter(prefix="/v1", tags=["negocios"])


def _device_info(d: DeviceIn) -> service.DeviceInfo:
    return service.DeviceInfo(install_id=d.id, name=d.name, platform=d.platform, app_version=d.app_version)


def business_out(b: Business) -> BusinessOut:
    return BusinessOut(
        id=b.id,
        name=b.trade_name or b.legal_name,
        business_type=b.business_type,
        tax_regime=b.tax_regime,
        ruc=b.ruc,
        status=b.status,
    )


def device_out(d: Device) -> DeviceOut:
    return DeviceOut(
        id=d.id,
        device_code=d.device_code,
        name=d.name,
        platform=d.platform,
        status=d.status,
        revoked_at=d.revoked_at,
        last_seen_at=d.last_seen_at,
    )


@router.post("/businesses", response_model=BusinessSessionOut, summary="Crea un negocio y entra en él")
async def create_business(
    body: BusinessCreateIn,
    principal: Annotated[Principal, Depends(authenticated)],
    request: Request,
    response: Response,
) -> BusinessSessionOut:
    async with platform_transaction() as session:
        result = await service.create_business(
            session,
            user_id=principal.user_id,
            business_id=body.id,
            legal_name=body.name,
            business_type=body.business_type,
            tax_regime=body.tax_regime,
            device=_device_info(body.device),
            request_id=request_id(request),
        )
        # La sesión sin negocio de este dispositivo se reemplaza por la del negocio.
        if result.created:
            await identity.revoke_family(session, principal.family_id, "business_created")
    response.status_code = status.HTTP_201_CREATED if result.created else status.HTTP_200_OK
    return BusinessSessionOut(
        business=business_out(result.business),
        device=device_out(result.device),
        tokens=tokens_out(result.tokens),
        role_code="owner",
    )


@router.post("/auth/switch-business", response_model=BusinessSessionOut, summary="Entra a otro negocio")
async def switch_business(
    body: SwitchBusinessIn, principal: Annotated[Principal, Depends(authenticated)], request: Request
) -> BusinessSessionOut:
    async with platform_transaction() as session:
        device, tokens = await service.switch_business(
            session,
            user_id=principal.user_id,
            current_family=principal.family_id,
            business_id=body.business_id,
            device=_device_info(body.device),
            request_id=request_id(request),
        )
        business = await service.get_business(session, body.business_id)
        memberships = await identity.memberships_of(session, principal.user_id)
    role = next(m.role_code for m in memberships if m.business_id == body.business_id)
    return BusinessSessionOut(
        business=business_out(business), device=device_out(device), tokens=tokens_out(tokens), role_code=role
    )


@router.get("/business", response_model=BusinessOut, summary="Negocio activo")
async def current_business(ctx: Annotated[BusinessContext, Depends(requires(None))]) -> BusinessOut:
    async with tenant_transaction(ctx.business_id) as session:
        return business_out(await service.get_business(session, ctx.business_id))


@router.post(
    "/members/invitations",
    response_model=InvitationOut,
    status_code=status.HTTP_201_CREATED,
    summary="Crea un código de invitación para compartir por WhatsApp",
)
async def invite(
    body: InvitationIn, ctx: Annotated[BusinessContext, Depends(requires("members.manage"))], request: Request
) -> InvitationOut:
    async with tenant_transaction(ctx.business_id) as session:
        code, invitation = await service.create_invitation(
            session,
            business_id=ctx.business_id,
            invited_by=ctx.user_id,
            role_code=body.role_code,
            request_id=request_id(request),
        )
    return InvitationOut(code=code, role_code=body.role_code, expires_at=invitation.expires_at)


@router.post("/invitations/accept", response_model=AcceptInvitationOut, summary="Acepta una invitación")
async def accept_invitation(
    body: AcceptInvitationIn, principal: Annotated[Principal, Depends(authenticated)], request: Request
) -> AcceptInvitationOut:
    async with platform_transaction() as session:
        business_id, role_code = await service.accept_invitation(
            session, user_id=principal.user_id, code=body.code, request_id=request_id(request)
        )
    return AcceptInvitationOut(business_id=business_id, role_code=role_code)


@router.get("/members", response_model=list[MemberOut], summary="Miembros del negocio")
async def members(ctx: Annotated[BusinessContext, Depends(requires("members.manage"))]) -> list[MemberOut]:
    async with tenant_transaction(ctx.business_id) as session:
        rows = await service.list_members(session, ctx.business_id)
    return [
        MemberOut(
            membership_id=r.membership_id,
            user_id=r.user_id,
            full_name=r.full_name,
            role_code=r.role_code,
            status=r.status,
        )
        for r in rows
    ]


@router.post(
    "/members/{membership_id}/revoke", status_code=status.HTTP_204_NO_CONTENT, summary="Quita a un miembro"
)
async def revoke_member(
    membership_id: UUID,
    body: ReasonIn,
    ctx: Annotated[BusinessContext, Depends(requires("members.manage"))],
    request: Request,
) -> Response:
    async with tenant_transaction(ctx.business_id) as session:
        await service.revoke_member(
            session,
            business_id=ctx.business_id,
            actor_id=ctx.user_id,
            membership_id=membership_id,
            reason=body.reason,
            request_id=request_id(request),
        )
    return Response(status_code=status.HTTP_204_NO_CONTENT)


@router.get("/devices", response_model=list[DeviceOut], summary="Celulares del negocio")
async def devices(ctx: Annotated[BusinessContext, Depends(requires("members.manage"))]) -> list[DeviceOut]:
    async with tenant_transaction(ctx.business_id) as session:
        return [device_out(d) for d in await service.list_devices(session, ctx.business_id)]


@router.post("/devices/{device_id}/revoke", response_model=DeviceOut, summary="Desconecta un celular")
async def revoke_device(
    device_id: UUID,
    body: ReasonIn,
    ctx: Annotated[BusinessContext, Depends(requires("members.manage"))],
    request: Request,
) -> DeviceOut:
    async with tenant_transaction(ctx.business_id) as session:
        device = await service.revoke_device(
            session,
            business_id=ctx.business_id,
            actor_id=ctx.user_id,
            device_id=device_id,
            reason=body.reason,
            request_id=request_id(request),
        )
        return device_out(device)


@router.put(
    "/membership/pin", status_code=status.HTTP_204_NO_CONTENT, summary="Define el PIN en este negocio"
)
async def set_pin(
    body: PinIn, ctx: Annotated[BusinessContext, Depends(requires(None))], request: Request
) -> Response:
    async with tenant_transaction(ctx.business_id) as session:
        await service.set_pin(
            session,
            business_id=ctx.business_id,
            membership_id=ctx.membership_id,
            user_id=ctx.user_id,
            pin=body.pin,
            request_id=request_id(request),
        )
    return Response(status_code=status.HTTP_204_NO_CONTENT)
