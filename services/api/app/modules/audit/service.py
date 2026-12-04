"""Registro de auditoría append-only (THREAT_MODEL §6.10). Se escribe en la MISMA transacción
que la operación auditada: si la operación se revierte, su registro también."""

from typing import Any
from uuid import UUID

from sqlalchemy.ext.asyncio import AsyncSession

from app.modules.audit.models import AuditLog


async def record(
    session: AsyncSession,
    *,
    action: str,
    actor_type: str = "user",
    actor_user_id: UUID | None = None,
    actor_device_id: UUID | None = None,
    business_id: UUID | None = None,
    entity_type: str | None = None,
    entity_id: UUID | None = None,
    before: dict[str, Any] | None = None,
    after: dict[str, Any] | None = None,
    reason: str | None = None,
    ip: str | None = None,
    request_id: str | None = None,
) -> None:
    session.add(
        AuditLog(
            business_id=business_id,
            actor_type=actor_type,
            actor_user_id=actor_user_id,
            actor_device_id=actor_device_id,
            action=action,
            entity_type=entity_type,
            entity_id=entity_id,
            before=before,
            after=after,
            reason=reason,
            ip=ip,
            request_id=request_id,
        )
    )
    await session.flush()
