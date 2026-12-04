"""Salud del servicio: vida (sin dependencias) y disponibilidad (con base de datos)."""

from typing import Literal

from fastapi import APIRouter, Depends
from pydantic import BaseModel
from sqlalchemy import text

from app.api.deps import public
from app.core.config import get_settings
from app.core.db import platform_transaction
from app.core.errors import AppError

router = APIRouter(prefix="/v1/health", tags=["salud"], dependencies=[Depends(public)])


class HealthOut(BaseModel):
    status: Literal["ok"]
    environment: str


@router.get("", response_model=HealthOut, summary="El proceso está vivo")
async def liveness() -> HealthOut:
    return HealthOut(status="ok", environment=get_settings().deploy_env)


@router.get("/ready", response_model=HealthOut, summary="El servicio puede atender (BD disponible)")
async def readiness() -> HealthOut:
    try:
        async with platform_transaction() as session:
            await session.execute(text("SELECT 1"))
    except Exception as exc:
        raise AppError(
            code="health.database_unavailable",
            title="Base de datos no disponible",
            status=503,
        ) from exc
    return HealthOut(status="ok", environment=get_settings().deploy_env)
