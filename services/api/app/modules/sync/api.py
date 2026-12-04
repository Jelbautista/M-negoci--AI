"""Endpoints de sincronización (API_CONTRACTS §5)."""

from datetime import datetime
from typing import Annotated, Any
from uuid import UUID

from fastapi import APIRouter, Depends, Query
from pydantic import AwareDatetime, BaseModel, Field

from app.api.deps import BusinessContext, requires
from app.core.db import tenant_transaction
from app.core.errors import AppError
from app.modules.businesses.models import Device
from app.modules.identity.service import business_device_id
from app.modules.sync import service

router = APIRouter(prefix="/v1/sync", tags=["sincronización"])

MAX_BATCH = 50


class OperationIn(BaseModel):
    op_id: UUID
    device_seq: int = Field(ge=1)
    op_type: str = Field(pattern=r"^[a-z_]+\.[a-z_]+$")
    entity_type: str = Field(pattern=r"^[a-z_]+$")
    entity_id: UUID
    occurred_at: AwareDatetime
    client_created_at: AwareDatetime
    schema_version: int = Field(default=1, ge=1, le=1)
    payload: dict[str, Any]


class PushIn(BaseModel):
    app_version: str | None = Field(default=None, max_length=40)
    client_now: AwareDatetime
    operations: list[OperationIn] = Field(min_length=1, max_length=MAX_BATCH)


class OpResultOut(BaseModel):
    op_id: UUID
    status: str
    result: dict[str, Any] | None = None
    error: dict[str, Any] | None = None


class PushOut(BaseModel):
    server_now: datetime
    clock_skew_ms: int
    results: list[OpResultOut]


class ChangeOut(BaseModel):
    seq: int
    entity_type: str
    entity_id: UUID
    change_type: str
    version: int | None
    data: dict[str, Any]


class ChangesOut(BaseModel):
    changes: list[ChangeOut]
    next_since: int
    has_more: bool


async def _device(ctx: BusinessContext) -> Device:
    device_id = business_device_id(ctx.principal.device_id, ctx.business_id)
    async with tenant_transaction(ctx.business_id) as session:
        device = await session.get(Device, device_id)
        if device is None:
            raise AppError(
                code="sync.device_unknown", title="Dispositivo no registrado en el negocio", status=409
            )
        return device


def _member(ctx: BusinessContext) -> service.Member:
    return service.Member(
        business_id=ctx.business_id,
        user_id=ctx.user_id,
        install_id=ctx.principal.device_id,
        role_code=ctx.role_code,
        permissions=ctx.permissions,
    )


@router.post("/push", response_model=PushOut, summary="Envía operaciones del celular (idempotente)")
async def push(body: PushIn, ctx: Annotated[BusinessContext, Depends(requires(None))]) -> PushOut:
    device = await _device(ctx)
    server_now = service.now_utc()
    skew_ms = int((body.client_now - server_now).total_seconds() * 1000)
    ops = [
        service.IncomingOp(
            op_id=o.op_id,
            device_seq=o.device_seq,
            op_type=o.op_type,
            entity_type=o.entity_type,
            entity_id=o.entity_id,
            occurred_at=o.occurred_at,
            client_created_at=o.client_created_at,
            payload=o.payload,
        )
        for o in body.operations
    ]
    results = await service.apply_batch(_member(ctx), device.id, device.device_code, ops, skew_ms)
    return PushOut(
        server_now=server_now,
        clock_skew_ms=skew_ms,
        results=[OpResultOut.model_validate(r) for r in results],
    )


@router.get("/changes", response_model=ChangesOut, summary="Cambios consolidados desde un cursor")
async def changes(
    ctx: Annotated[BusinessContext, Depends(requires(None))],
    since: Annotated[int, Query(ge=0)] = 0,
    limit: Annotated[int, Query(ge=1, le=500)] = 500,
) -> ChangesOut:
    device = await _device(ctx)
    return ChangesOut.model_validate(await service.changes_since(_member(ctx), device.id, since, limit))
