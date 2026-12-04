"""Contexto de una operación sincronizada y registro en el feed de cambios (SYNC_STRATEGY §4).

Los módulos de dominio reciben un ``OpContext`` y anotan cada entidad que cambian con
``record_change``; el pull incremental (``GET /v1/sync/changes``) lee ese feed.
"""

from dataclasses import dataclass, field
from datetime import datetime
from uuid import UUID

from sqlalchemy import text
from sqlalchemy.ext.asyncio import AsyncSession

ROLE_RANK = {"cashier": 1, "accountant": 1, "admin": 3, "owner": 4}


@dataclass(slots=True)
class OpContext:
    business_id: UUID
    user_id: UUID
    device_id: UUID  # id del dispositivo dentro del negocio (devices.id)
    device_code: int
    role_code: str
    permissions: tuple[str, ...]
    op_id: UUID
    occurred_at: datetime
    warnings: list[str] = field(default_factory=list)

    @property
    def role_rank(self) -> int:
        return ROLE_RANK.get(self.role_code, 1)


async def record_change(
    session: AsyncSession,
    ctx: OpContext,
    entity_type: str,
    entity_id: UUID,
    *,
    version: int | None = None,
    change_type: str = "upsert",
) -> None:
    await session.execute(
        text(
            "INSERT INTO sync_changes (business_id, entity_type, entity_id, change_type, entity_version,"
            " origin_op_id, origin_device_id) VALUES (:b, :t, :e, :c, :v, :o, :d)"
        ),
        {
            "b": ctx.business_id,
            "t": entity_type,
            "e": entity_id,
            "c": change_type,
            "v": version,
            "o": ctx.op_id,
            "d": ctx.device_id,
        },
    )
