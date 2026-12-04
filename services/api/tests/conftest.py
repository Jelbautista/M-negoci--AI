"""Fixtures de prueba.

Las pruebas marcadas ``db`` crean una base de datos temporal en el servidor indicado por
``TEST_DATABASE_URL`` (rol con permiso para crear bases y roles), aplican las migraciones con
Alembic y la borran al final. Sin ``TEST_DATABASE_URL`` esas pruebas se omiten y pytest lo informa.
"""

import os
import secrets
import uuid
from collections.abc import AsyncIterator, Callable, Iterator
from dataclasses import dataclass
from pathlib import Path
from typing import Any

import psycopg
import pytest
from alembic import command
from alembic.config import Config
from sqlalchemy.engine import URL, make_url

API_ROOT = Path(__file__).resolve().parents[1]
TEST_DATABASE_URL = os.environ.get("TEST_DATABASE_URL")
APP_ROLE = "minegocio_app_pytest"
APP_ROLE_PASSWORD = "pytest-only-not-a-secret"

os.environ.setdefault("MINEGOCIO_DEPLOY_ENV", "test")
os.environ.setdefault("MINEGOCIO_LOG_JSON", "true")


def pytest_collection_modifyitems(config: pytest.Config, items: list[pytest.Item]) -> None:
    if TEST_DATABASE_URL:
        return
    skip = pytest.mark.skip(reason="TEST_DATABASE_URL no definido: se omiten pruebas de BD")
    for item in items:
        if "db" in item.keywords:
            item.add_marker(skip)


@pytest.fixture
def anyio_backend() -> str:
    return "asyncio"


def libpq_dsn(url: URL) -> str:
    return url.set(drivername="postgresql").render_as_string(hide_password=False)


@dataclass(frozen=True)
class TempDatabase:
    admin_url: URL  # superusuario, base temporal (salta RLS: solo para preparar datos)
    app_url: URL  # rol de aplicación sin privilegios (sujeto a RLS)

    @property
    def admin_dsn(self) -> str:
        return libpq_dsn(self.admin_url)

    @property
    def app_dsn(self) -> str:
        return libpq_dsn(self.app_url)


def alembic_config(url: URL) -> Config:
    cfg = Config(str(API_ROOT / "alembic.ini"))
    cfg.set_main_option("script_location", str(API_ROOT / "migrations"))
    cfg.set_main_option("sqlalchemy.url", url.render_as_string(hide_password=False).replace("%", "%%"))
    return cfg


def create_temp_database(prefix: str) -> URL:
    assert TEST_DATABASE_URL
    server = make_url(TEST_DATABASE_URL)
    name = f"{prefix}_{uuid.uuid4().hex[:10]}"
    with psycopg.connect(libpq_dsn(server), autocommit=True) as conn:
        conn.execute(f'CREATE DATABASE "{name}"')
        conn.execute(
            f"""DO $$ BEGIN
                  IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = '{APP_ROLE}') THEN
                    CREATE ROLE {APP_ROLE} LOGIN NOSUPERUSER NOBYPASSRLS NOCREATEDB NOCREATEROLE;
                  END IF;
                END $$"""
        )
        conn.execute(f"ALTER ROLE {APP_ROLE} PASSWORD '{APP_ROLE_PASSWORD}'")
    return server.set(database=name)


def drop_database(url: URL) -> None:
    assert TEST_DATABASE_URL
    server = make_url(TEST_DATABASE_URL)
    with psycopg.connect(libpq_dsn(server), autocommit=True) as conn:
        conn.execute(f'DROP DATABASE IF EXISTS "{url.database}" WITH (FORCE)')


@pytest.fixture(scope="session")
def test_db() -> Iterator[TempDatabase]:
    url = create_temp_database("minegocio_test")
    os.environ["MINEGOCIO_APP_DB_ROLE"] = APP_ROLE
    try:
        command.upgrade(alembic_config(url), "head")
        yield TempDatabase(
            admin_url=url,
            app_url=url.set(username=APP_ROLE, password=APP_ROLE_PASSWORD),
        )
    finally:
        drop_database(url)


@pytest.fixture
def admin_conn(test_db: TempDatabase) -> Iterator[psycopg.Connection]:
    """Conexión de superusuario dentro de una transacción que se revierte al final de la prueba."""
    with psycopg.connect(test_db.admin_dsn) as conn:
        yield conn
        conn.rollback()


@pytest.fixture
async def api(test_db: TempDatabase, monkeypatch: pytest.MonkeyPatch) -> AsyncIterator["ApiClient"]:
    """Cliente HTTP contra la app real, conectada con el rol de aplicación (sujeto a RLS)."""
    import httpx

    from app.core import config, db

    monkeypatch.setenv("MINEGOCIO_DATABASE_URL", test_db.app_url.render_as_string(hide_password=False))
    config.get_settings.cache_clear()
    db.get_engine.cache_clear()
    from app.main import create_app

    app = create_app()
    clients: list[httpx.AsyncClient] = []

    def make_client() -> httpx.AsyncClient:
        ip = f"10.{secrets.randbelow(250)}.{secrets.randbelow(250)}.{secrets.randbelow(250) + 1}"
        transport = httpx.ASGITransport(app=app, client=(ip, 40000))
        client = httpx.AsyncClient(transport=transport, base_url="http://test")
        clients.append(client)
        return client

    try:
        yield ApiClient(make_client)
    finally:
        for c in clients:
            await c.aclose()
        await db.get_engine().dispose()
        config.get_settings.cache_clear()
        db.get_engine.cache_clear()


class ApiClient:
    """Fábrica de clientes (cada uno simula un celular distinto, con su IP)."""

    def __init__(self, factory: Callable[[], Any]) -> None:
        self.new_client = factory


def random_phone() -> str:
    return f"+519{secrets.randbelow(10**8):08d}"
