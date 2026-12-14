# MiNegocio AI

> **"Dime qué vendes y te ayudo a organizarlo".**

Plataforma de gestión comercial *offline-first* para microempresas y pequeños negocios del Perú:
ventas, compras, inventario, cobros, comprobantes electrónicos y resultados, desde un celular Android.

**Estado actual: Fase 2 (MVP comercial), incremento 2.2 completado.** La app ya vende: alta rápida de
productos, venta en 3 toques con efectivo (vuelto), Yape o Plin, **con o sin internet**, y
sincronización automática entre celulares del mismo negocio. Faltan compras, conteos, fiado,
anulaciones, caja y gastos (incremento 2.3). Avance detallado en
[docs/PROGRESS.md](docs/PROGRESS.md).

> Historia del repositorio: la Fase 0 se escribió en `hanna-mia/minegocio-ai/` y se trasladó aquí
> con su historial (`git subtree split`) el 2026-11-20. Pregunta Q1 del
> [informe de Fase 0](docs/PHASE0_REPORT.md) resuelta.

## Mapa de documentos

| Documento | Contenido |
|---|---|
| [docs/PHASE0_REPORT.md](docs/PHASE0_REPORT.md) | **Empiece aquí.** Informe de decisiones técnicas, riesgos y preguntas bloqueantes |
| [docs/requirements/PRD.md](docs/requirements/PRD.md) | Requisitos de producto, personas, métricas y alcance |
| [docs/requirements/MODULE_SPECS.md](docs/requirements/MODULE_SPECS.md) | Especificación de los 16 módulos (A–P) |
| [docs/requirements/USER_STORIES.md](docs/requirements/USER_STORIES.md) | Historias de usuario con criterios de aceptación |
| [docs/requirements/BACKLOG.md](docs/requirements/BACKLOG.md) | Backlog priorizado por fase |
| [docs/architecture/SYSTEM_ARCHITECTURE.md](docs/architecture/SYSTEM_ARCHITECTURE.md) | Arquitectura del sistema y justificación del stack |
| [docs/architecture/C4.md](docs/architecture/C4.md) | Diagramas C4 (contexto, contenedores, componentes) |
| [docs/architecture/DATABASE_DESIGN.md](docs/architecture/DATABASE_DESIGN.md) | Modelo de datos (servidor PostgreSQL y dispositivo SQLite) |
| [docs/architecture/SYNC_STRATEGY.md](docs/architecture/SYNC_STRATEGY.md) | Sincronización offline-first y resolución de conflictos |
| [docs/architecture/SEQUENCE_DIAGRAMS.md](docs/architecture/SEQUENCE_DIAGRAMS.md) | Diagramas de secuencia de los flujos críticos |
| [docs/architecture/API_CONTRACTS.md](docs/architecture/API_CONTRACTS.md) | Contratos de la API REST |
| [docs/ux/FIRST_SALE_FLOW.md](docs/ux/FIRST_SALE_FLOW.md) | Onboarding y flujo de primera venta |
| [docs/sunat/INTEGRATION_PLAN.md](docs/sunat/INTEGRATION_PLAN.md) | Plan de integración SUNAT y estado de verificación normativa |
| [docs/security/THREAT_MODEL.md](docs/security/THREAT_MODEL.md) | Modelo de amenazas (STRIDE) y controles |
| [docs/decisions/](docs/decisions/README.md) | Registro de decisiones arquitectónicas (ADR) |
| [docs/ROADMAP.md](docs/ROADMAP.md) | Fases 0–6 con criterios de salida |
| [docs/TEST_PLAN.md](docs/TEST_PLAN.md) | Estrategia de pruebas y criterios de calidad |
| [docs/PROGRESS.md](docs/PROGRESS.md) | Bitácora de avance con evidencias |

## Stack decidido (resumen)

| Capa | Tecnología | ADR |
|---|---|---|
| App móvil | Flutter + Dart, Android primero; Riverpod; Drift (SQLite cifrado con SQLite3MultipleCiphers) | [ADR-001](docs/decisions/ADR-001.md), [ADR-010](docs/decisions/ADR-010.md) |
| Backend | Python 3.12+, FastAPI, SQLAlchemy 2, Alembic, Pydantic v2 | [ADR-001](docs/decisions/ADR-001.md) |
| Base de datos | PostgreSQL 16+ con Row Level Security | [ADR-005](docs/decisions/ADR-005.md) |
| Tareas asíncronas | Cola sobre PostgreSQL (sin Redis al inicio) | [ADR-007](docs/decisions/ADR-007.md) |
| Migraciones | DDL explícita + modelos espejo con prueba de deriva; driver psycopg 3 | [ADR-009](docs/decisions/ADR-009.md) |
| Sincronización | Bitácora de operaciones de dominio idempotentes | [ADR-002](docs/decisions/ADR-002.md) |
| Facturación | Interfaz `BillingProvider`; PSE/OSE como primer proveedor | [ADR-004](docs/decisions/ADR-004.md) |
| Dinero | Decimal exacto; nunca coma flotante | [ADR-003](docs/decisions/ADR-003.md) |
| IA | Capa opcional con confirmación humana obligatoria | [ADR-006](docs/decisions/ADR-006.md) |

## Cómo trabajar

```bash
make setup            # dependencias de la API (uv)
make up               # postgres + migraciones + API en http://localhost:8000 (Docker)
make lint             # ruff, mypy estricto, límites de arquitectura (import-linter)
make test             # pytest; las pruebas de BD usan TEST_DATABASE_URL (PostgreSQL 16+)
make check-docs       # documentos obligatorios y enlaces internos
make check-schema     # esquema borrador de Fase 0 (41 aserciones)
make check-diagrams   # renderiza los diagramas Mermaid (Node 18+ y Chromium)
make mobile-test      # análisis y pruebas de la app (Flutter 3.50+)
make e2e              # contrato app <-> API real con una base temporal
```

La CI (`.github/workflows/ci.yml`) ejecuta lo mismo en cada push a `main` y en cada pull request.

## Estructura

```
apps/mobile/            Flutter (feature-first): primer uso, PIN, base cifrada con outbox
services/api/           FastAPI, monolito modular (ver services/api/README.md)
  app/core/             config, errores RFC 9457, logs sin datos personales, BD + RLS, uuid7, dinero
  app/modules/          un paquete por dominio (identity, businesses, audit, …)
  migrations/           Alembic con DDL explícita (ADR-009)
  tests/                unitarias, propiedades (Hypothesis) y contra PostgreSQL real
db/phase0/              esquema borrador completo (especificación) y sus aserciones
infra/                  docker-compose de desarrollo e inicialización de PostgreSQL
docs/                   documentación viva
tools/                  scripts de verificación
```
