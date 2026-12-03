"""Acceso a PostgreSQL con aislamiento por negocio (ADR-005).

Cada caso de uso abre UNA transacción y fija ``app.business_id`` con ``set_config(..., true)``
(equivalente a ``SET LOCAL``): al terminar la transacción el contexto desaparece, por lo que no
puede filtrarse a la siguiente petición que reutilice la conexión del pool.
"""

from collections.abc import AsyncIterator
from contextlib import asynccontextmanager
from functools import lru_cache
from uuid import UUID

from sqlalchemy import MetaData, func, select
from sqlalchemy.ext.asyncio import (
    AsyncEngine,
    AsyncSession,
    async_sessionmaker,
    create_async_engine,
)
from sqlalchemy.orm import DeclarativeBase

from app.core.config import get_settings

NAMING_CONVENTION = {
    "ix": "ix_%(table_name)s_%(column_0_N_name)s",
    "uq": "uq_%(table_name)s_%(column_0_N_name)s",
    "ck": "ck_%(table_name)s_%(constraint_name)s",
    "fk": "fk_%(table_name)s_%(column_0_N_name)s_%(referred_table_name)s",
    "pk": "pk_%(table_name)s",
}


class Base(DeclarativeBase):
    metadata = MetaData(naming_convention=NAMING_CONVENTION)


@lru_cache
def get_engine(url: str | None = None) -> AsyncEngine:
    return create_async_engine(url or get_settings().database_url, pool_pre_ping=True)


def session_factory(engine: AsyncEngine | None = None) -> async_sessionmaker[AsyncSession]:
    return async_sessionmaker(engine or get_engine(), expire_on_commit=False)


@asynccontextmanager
async def tenant_transaction(
    business_id: UUID, engine: AsyncEngine | None = None
) -> AsyncIterator[AsyncSession]:
    """Abre una transacción con el contexto de negocio fijado para Row Level Security."""
    async with session_factory(engine)() as session, session.begin():
        await session.execute(select(func.set_config("app.business_id", str(business_id), True)))
        yield session


@asynccontextmanager
async def platform_transaction(engine: AsyncEngine | None = None) -> AsyncIterator[AsyncSession]:
    """Transacción sin contexto de negocio (registro de usuarios, salud). RLS no muestra datos de negocio."""
    async with session_factory(engine)() as session, session.begin():
        yield session
