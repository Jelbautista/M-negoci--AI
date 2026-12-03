# API MiNegocio AI

Monolito modular FastAPI (ADR-001). Python 3.12+, gestionado con [uv](https://docs.astral.sh/uv/).

## Comandos

```bash
uv sync                                  # instala dependencias (incluye las de desarrollo)
uv run uvicorn app.main:app --reload     # API en http://127.0.0.1:8000/v1/openapi.json
uv run alembic upgrade head              # requiere MINEGOCIO_MIGRATIONS_DATABASE_URL
uv run pytest                            # pruebas (las de BD requieren TEST_DATABASE_URL)
uv run ruff check . && uv run ruff format --check .
uv run mypy
uv run lint-imports                      # límites de arquitectura
```

## Variables de entorno

| Variable | Uso | Ejemplo (solo desarrollo) |
|---|---|---|
| `MINEGOCIO_DEPLOY_ENV` | `local`, `test`, `staging`, `production` | `local` |
| `MINEGOCIO_DATABASE_URL` | Conexión de la app (rol sin privilegios, sujeto a RLS) | `postgresql+psycopg://minegocio_app:minegocio_app@localhost:5432/minegocio` |
| `MINEGOCIO_MIGRATIONS_DATABASE_URL` | Conexión del rol migrador (dueño del esquema) | `postgresql+psycopg://postgres:postgres@localhost:5432/minegocio` |
| `MINEGOCIO_APP_DB_ROLE` | Rol que recibe los permisos en las migraciones | `minegocio_app` |
| `MINEGOCIO_BILLING_PROVIDER` | `fake` obligatorio en `local` y `test` | `fake` |
| `TEST_DATABASE_URL` | Superusuario de un PostgreSQL de pruebas; cada ejecución crea y borra su propia base | `postgresql+psycopg://postgres:postgres@localhost:5432/postgres` |

## Estructura

```
app/
  core/       config, errores RFC 9457, logging sin datos personales, BD con contexto de negocio, uuid7, dinero
  api/        routers transversales (salud)
  modules/    un paquete por dominio (identity, businesses, audit, … ver docs/requirements/MODULE_SPECS.md)
migrations/   Alembic; DDL explícita (ADR-009)
tests/
```
