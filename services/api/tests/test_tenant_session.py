"""El helper ``tenant_transaction`` aplica el contexto de negocio de forma efectiva (ADR-005)."""

from typing import Any
from uuid import UUID, uuid4

import psycopg
import pytest
from sqlalchemy import select
from sqlalchemy.ext.asyncio import create_async_engine

from app.core.db import tenant_transaction
from app.modules.businesses.models import Establishment
from tests.test_db_constraints import new_business, new_establishment, new_user

pytestmark = [pytest.mark.db, pytest.mark.anyio]


async def test_tenant_transaction_filtra_por_negocio(test_db: Any) -> None:
    with psycopg.connect(test_db.admin_dsn) as conn:
        owner = new_user(conn)
        a, b = new_business(conn, owner), new_business(conn, owner)
        est_a, est_b = new_establishment(conn, a), new_establishment(conn, b)
        conn.commit()

    engine = create_async_engine(test_db.app_url)
    try:
        async with tenant_transaction(a, engine) as session:
            ids = set((await session.scalars(select(Establishment.id))).all())
        assert est_a in ids
        assert est_b not in ids

        async with tenant_transaction(b, engine) as session:
            ids = set((await session.scalars(select(Establishment.id))).all())
        assert ids == {est_b}

        async with tenant_transaction(UUID(int=uuid4().int), engine) as session:
            assert (await session.scalars(select(Establishment.id))).all() == []
    finally:
        await engine.dispose()


async def test_readiness_con_base_de_datos(test_db: Any, monkeypatch: pytest.MonkeyPatch) -> None:
    import httpx

    from app.core import config, db

    monkeypatch.setenv("MINEGOCIO_DATABASE_URL", test_db.app_url.render_as_string(hide_password=False))
    config.get_settings.cache_clear()
    db.get_engine.cache_clear()
    try:
        from app.main import create_app

        transport = httpx.ASGITransport(app=create_app())
        async with httpx.AsyncClient(transport=transport, base_url="http://test") as client:
            ok = await client.get("/v1/health/ready")
        assert ok.status_code == 200
        await db.get_engine().dispose()

        monkeypatch.setenv("MINEGOCIO_DATABASE_URL", "postgresql+psycopg://nadie:x@127.0.0.1:1/nada")
        config.get_settings.cache_clear()
        db.get_engine.cache_clear()
        transport = httpx.ASGITransport(app=create_app())
        async with httpx.AsyncClient(transport=transport, base_url="http://test") as client:
            down = await client.get("/v1/health/ready")
        assert down.status_code == 503
        assert down.json()["code"] == "health.database_unavailable"
    finally:
        await db.get_engine().dispose()
        config.get_settings.cache_clear()
        db.get_engine.cache_clear()
