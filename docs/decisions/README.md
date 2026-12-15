# Registro de decisiones arquitectónicas (ADR)

Formato: contexto → decisión → alternativas → consecuencias. Estados: *Propuesta* (pendiente de
revisión del responsable del producto), *Aceptada*, *Reemplazada por ADR-NNN*.

| ADR | Título | Estado | Fecha |
|---|---|---|---|
| [ADR-001](ADR-001.md) | Monolito modular con Flutter + FastAPI + PostgreSQL | Propuesta | 2026-11-19 |
| [ADR-002](ADR-002.md) | Sincronización por bitácora de operaciones de dominio idempotentes | Propuesta | 2026-11-19 |
| [ADR-003](ADR-003.md) | Representación exacta del dinero y algoritmo de impuestos por línea | Propuesta | 2026-11-19 |
| [ADR-004](ADR-004.md) | Facturación detrás de `BillingProvider`, con PSE/OSE externo como primer proveedor | Propuesta | 2026-11-19 |
| [ADR-005](ADR-005.md) | Multiempresa por fila con FK compuestas y Row Level Security | Propuesta | 2026-11-19 |
| [ADR-006](ADR-006.md) | IA como capa opcional de propuestas con confirmación humana | Propuesta | 2026-11-19 |
| [ADR-007](ADR-007.md) | Cola de tareas sobre PostgreSQL (sin *broker* al inicio) | Propuesta | 2026-11-19 |
| [ADR-008](ADR-008.md) | Ventas como hechos append-only y stock negativo permitido | Propuesta | 2026-11-19 |
| [ADR-009](ADR-009.md) | Migraciones con DDL explícita, modelos espejo y un solo driver (psycopg 3) | Propuesta | 2026-12-03 |
| [ADR-010](ADR-010.md) | Autenticación, sesión por dispositivo y cifrado local | Propuesta | 2026-12-04 |
| [ADR-011](ADR-011.md) | Venta local y motor de sincronización de la app | Propuesta | 2026-12-14 |
| [ADR-012](ADR-012.md) | Operaciones sin conexión con autoridad del servidor (fiado, anulaciones, caja) | Propuesta | 2026-12-15 |
