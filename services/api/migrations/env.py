"""Entorno de Alembic. Las migraciones corren con el rol migrador, nunca con el de la aplicación."""

import os

from alembic import context
from sqlalchemy import create_engine, pool

from app.core.db import Base
from app.modules.audit import models as _audit  # noqa: F401  (registra tablas en Base.metadata)
from app.modules.businesses import models as _businesses  # noqa: F401
from app.modules.catalog import models as _catalog  # noqa: F401
from app.modules.customers import models as _customers  # noqa: F401
from app.modules.finance import models as _finance  # noqa: F401
from app.modules.identity import models as _identity  # noqa: F401
from app.modules.inventory import models as _inventory  # noqa: F401
from app.modules.purchasing import models as _purchasing  # noqa: F401
from app.modules.sales import models as _sales  # noqa: F401
from app.modules.sync import models as _sync  # noqa: F401

config = context.config
target_metadata = Base.metadata


def _url() -> str:
    url = config.get_main_option("sqlalchemy.url") or os.environ.get("MINEGOCIO_MIGRATIONS_DATABASE_URL")
    if not url:
        raise RuntimeError("defina MINEGOCIO_MIGRATIONS_DATABASE_URL (rol migrador)")
    return url


def run_migrations_offline() -> None:
    context.configure(url=_url(), target_metadata=target_metadata, literal_binds=True)
    with context.begin_transaction():
        context.run_migrations()


def run_migrations_online() -> None:
    engine = create_engine(_url(), poolclass=pool.NullPool)
    with engine.connect() as connection:
        context.configure(connection=connection, target_metadata=target_metadata)
        with context.begin_transaction():
            context.run_migrations()


if context.is_offline_mode():
    run_migrations_offline()
else:
    run_migrations_online()
