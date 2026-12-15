"""Migraciones reversibles y modelos sin deriva respecto de la base real."""

import psycopg
import pytest
from alembic import command
from sqlalchemy import create_engine, inspect
from sqlalchemy.dialects import postgresql

from app.core.db import Base
from app.modules.audit import models as _audit  # noqa: F401
from app.modules.businesses import models as _businesses  # noqa: F401
from app.modules.catalog import models as _catalog  # noqa: F401
from app.modules.customers import models as _customers  # noqa: F401
from app.modules.finance import models as _finance  # noqa: F401
from app.modules.identity import models as _identity  # noqa: F401
from app.modules.inventory import models as _inventory  # noqa: F401
from app.modules.purchasing import models as _purchasing  # noqa: F401
from app.modules.sales import models as _sales  # noqa: F401
from app.modules.sync import models as _sync  # noqa: F401
from tests.conftest import (
    TempDatabase,
    alembic_config,
    create_temp_database,
    drop_database,
    libpq_dsn,
)

pytestmark = pytest.mark.db


def _tables(dsn: str) -> set[str]:
    with psycopg.connect(dsn) as conn:
        rows = conn.execute("SELECT tablename FROM pg_tables WHERE schemaname = 'public'").fetchall()
    return {r[0] for r in rows} - {"alembic_version"}


def test_upgrade_downgrade_upgrade() -> None:
    url = create_temp_database("minegocio_migr")
    try:
        cfg = alembic_config(url)
        command.upgrade(cfg, "head")
        assert _tables(libpq_dsn(url)) == set(Base.metadata.tables)
        command.downgrade(cfg, "base")
        assert _tables(libpq_dsn(url)) == set()
        command.upgrade(cfg, "head")
        assert _tables(libpq_dsn(url)) == set(Base.metadata.tables)
    finally:
        drop_database(url)


def test_modelos_coinciden_con_la_base(test_db: TempDatabase) -> None:
    dialect = postgresql.dialect()
    engine = create_engine(test_db.admin_url)
    try:
        insp = inspect(engine)
        db_tables = set(insp.get_table_names()) - {"alembic_version"}
        assert db_tables == set(Base.metadata.tables), "tablas sin modelo o modelos sin tabla"
        problems: list[str] = []
        for name, table in Base.metadata.tables.items():
            db_cols = {c["name"]: c for c in insp.get_columns(name)}
            model_cols = {c.name: c for c in table.columns}
            if set(db_cols) != set(model_cols):
                problems.append(f"{name}: columnas {sorted(set(db_cols) ^ set(model_cols))}")
                continue
            for col_name, col in model_cols.items():
                db_col = db_cols[col_name]
                model_type = col.type.compile(dialect=dialect)
                db_type = db_col["type"].compile(dialect=dialect)
                if model_type != db_type:
                    problems.append(f"{name}.{col_name}: tipo modelo {model_type} != BD {db_type}")
                if bool(col.nullable) != bool(db_col["nullable"]):
                    problems.append(
                        f"{name}.{col_name}: nullable modelo {col.nullable} != BD {db_col['nullable']}"
                    )
        assert not problems, "\n".join(problems)
    finally:
        engine.dispose()
