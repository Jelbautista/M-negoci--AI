# Bitácora de avance — MiNegocio AI

Cada entrada registra el trabajo hecho, la **evidencia** (comando y resultado real) y los
problemas encontrados. Nunca se registra un resultado que no se haya ejecutado.

---

## 2026-12-03 — Fase 1, incremento 1: monorepo, CI, núcleo del backend y primera migración

Rama `fase-1/fundamentos`. Backlog: F1-01 a F1-05 (y avance parcial de F1-06 y F1-13).

### Trabajo completado

- **Monorepo** (F1-01): `services/api`, `apps/mobile` (pendiente), `infra`, `Makefile`,
  `.editorconfig`, `.gitignore` y plantilla de PR con la definición de "Hecho".
- **Docker Compose** (F1-02): `postgres` (con rol de aplicación sin privilegios), `migrate` y `api`.
  MinIO y Mailpit se incorporarán cuando un módulo los use.
- **CI** (F1-03): jobs `api` (ruff, formato, mypy estricto, import-linter, pytest con PostgreSQL 16),
  `schema-draft` (aserciones de Fase 0) y `docs` (documentos y diagramas).
- **Núcleo del backend** (F1-04): configuración por entorno con salvaguardas de facturación; errores
  RFC 9457 con `code` estable; logs JSON que enmascaran celulares, documentos y tokens; `X-Request-Id`;
  uuid7 (RFC 9562); `Money` según ADR-003; `tenant_transaction` con `SET LOCAL app.business_id`;
  salud `/v1/health` y `/v1/health/ready`; OpenAPI en `/v1/openapi.json`.
- **Migración 0001** (F1-05): `users`, `roles` (con los 4 roles del sistema), `businesses`,
  `establishments`, `memberships`, `devices` y `audit_logs`, con RLS, triggers y permisos del rol de
  aplicación sin `DELETE`. Decisiones registradas en [ADR-009](decisions/ADR-009.md).
- `devices.revoked_at` añadido (escenario E9 de sincronización), también en el borrador de Fase 0.

### Evidencia

| Verificación | Resultado real |
|---|---|
| `uv run pytest` con PostgreSQL 16.15 (Python 3.13) | **56 passed**, 0 omitidas |
| Mismo job con Python 3.12 y `uv sync --frozen` (como la CI) | **56 passed**; ruff, formato y mypy estricto sin errores; import-linter 3/3 contratos |
| Prueba negativa de import-linter (import de `sqlalchemy` en `app/core/money.py`) | Contrato **BROKEN** como se esperaba; archivo restaurado |
| `actionlint` sobre `.github/workflows/ci.yml` | Sin errores |
| `docker compose -f infra/docker-compose.yml config` | Válido |
| `tools/check_schema.sh` tras añadir `revoked_at` | 29 tablas, 41/41 aserciones |

Las pruebas cubren: propiedades de dinero (valor + impuesto = total, 2 decimales, cabecera = Σ líneas,
diferencia con el impuesto teórico ≤ S/ 0,005); uuid7 (versión, orden, unicidad); salvaguardas de
entorno; enmascaramiento en logs; contrato de errores (dominio, validación, 404, 500 sin filtrar
detalles); migración reversible y sin deriva entre modelos y base; restricciones portadas de la
Fase 0 (E.164, RUC, local principal único, FK compuesta entre negocios, membresía única, dispositivos,
auditoría append-only); RLS con el rol real (sin contexto no ve nada, no ve ni escribe otro negocio,
el contexto no se filtra a la transacción siguiente, no puede borrar); `tenant_transaction`; y
`/v1/health/ready` con la base disponible (200) y caída (503).

### No verificado en este entorno (pendiente)

- **Construcción de la imagen Docker y `make up`**: el entorno de trabajo no tiene demonio Docker.
- **Primera ejecución de la CI en GitHub**: se verá al subir la rama.
- `tools/check_diagrams.sh` en la CI descarga Chromium con mermaid-cli; aquí se probó con el Chromium local.

### Problemas encontrados

1. `hatchling` exige el `README.md` declarado en `pyproject.toml`: se creó `services/api/README.md`.
2. import-linter requiere `include_external_packages = true` para prohibir paquetes externos.
3. La primera prueba negativa del contrato no era válida (el `import` quedó dentro del docstring);
   se repitió correctamente.

---

## 2026-11-20 — Traslado al repositorio propio (Q1 resuelta)

- Se creó el repositorio `M-negoci--AI`. El contenido de `hanna-mia/minegocio-ai/` se trasladó con
  `git subtree split --prefix=minegocio-ai`, conservando el historial; la carpeta pasa a ser la raíz.
- Se actualizaron la nota de ubicación del README, la pregunta Q1 del informe y esta bitácora.
- Verificación tras el traslado (rutas relativas a la nueva raíz):
  `tools/check_docs.sh` → 14/14 obligatorios, 125 enlaces internos válidos ·
  `tools/check_schema.sh` → 29 tablas, 41/41 aserciones PASS ·
  `tools/check_diagrams.sh` → 15/15 diagramas renderizados.

---

## 2026-11-19 — Fase 0: planificación integral

### Trabajo completado

- Inspección del entorno: el repositorio `hanna-mia` contiene un sitio estático ajeno al producto
  (preventa de panetón). Para no mezclar proyectos, MiNegocio AI se creó en `minegocio-ai/` (ver Q1
  en el [informe](PHASE0_REPORT.md)).
- Herramientas disponibles: Python 3.13, uv, Poetry, Node 22, PostgreSQL 16 (cliente y servidor) y
  Chromium. **No disponibles**: Flutter/Dart SDK y demonio de Docker (la CLI existe, el demonio no
  responde).
- Investigación normativa SUNAT y de protección de datos (búsqueda web; el acceso directo a
  `sunat.gob.pe` y `cpe.sunat.gob.pe` está bloqueado por la red de la sesión).
- Documentos creados: los 14 obligatorios + especificación de módulos, contratos API, diagramas de
  secuencia, flujo de primera venta, 8 ADR e informe de Fase 0.
- Esquema relacional borrador **ejecutable** (29 tablas) con batería de pruebas.

### Evidencia

| Verificación | Comando | Resultado |
|---|---|---|
| Esquema de BD | `tools/check_schema.sh` (PostgreSQL 16.15 local) | **29 tablas creadas; 41/41 aserciones PASS** (T00–T40 + FIN) |
| Documentación | `tools/check_docs.sh` | **14/14 documentos obligatorios; 126 enlaces internos válidos**; 27 archivos .md |
| Diagramas | `tools/check_diagrams.sh` (mermaid-cli 11.4.2 + Chromium) | **15/15 diagramas renderizados sin error** |

Aserciones del esquema (resumen): aislamiento por FK compuestas (T01–T02) y RLS (T36–T40);
cálculo de IGV incluido y stock negativo visible (T03–T04); cuadre de totales (T05–T07);
idempotencia del kardex (T08); kardex append-only y motivo obligatorio (T09–T10); inmutabilidad y
anulación compensatoria de ventas y cobros (T11–T20); idempotencia de sincronización (T21–T25);
comprobantes: aceptación solo con evidencia, bloqueo de producción, factura con RUC, un comprobante
vigente por venta, inmutabilidad, estados terminales, NC con referencia, sin borrado (T26–T34);
auditoría inmutable (T35).

### Problemas encontrados y corregidos (detectados por las pruebas)

1. `check_sale_totals()` usaba `CASE … NEW.sale_id …`: PL/pgSQL resuelve el campo aunque la rama no
   se ejecute y fallaba en la tabla `sales`. **Corregido** con `IF/ELSE`.
2. Los códigos de error `P0002`, `P0003` y `P0004` están reservados (`no_data_found`,
   `too_many_rows`, `assert_failure`); `assert_failure` no se puede capturar con `WHEN OTHERS`.
   **Corregido**: clase propia `MN001`–`MN004`, documentada en el encabezado del esquema.
3. Tres diagramas de secuencia no renderizaban porque `;` separa sentencias en Mermaid.
   **Corregido** (se usa `·`).

### Pendiente

- Revisión de los entregables por el responsable del producto (P0-09).
- Respuestas a las preguntas bloqueantes Q1–Q8.
- Validación tributaria (P0-11) y legal (privacidad) por especialistas.
- Entrevistas con comerciantes (P0-12).
