# Bitácora de avance — MiNegocio AI

Cada entrada registra el trabajo hecho, la **evidencia** (comando y resultado real) y los
problemas encontrados. Nunca se registra un resultado que no se haya ejecutado.

---

## 2026-12-15 — Fase 2, incremento 2.3: compras, conteo, fiado, anulaciones, caja y gastos

Rama `fase-2/operaciones` (parte de `fase-2/app-venta`; PR #1–#4 aún sin merge). Backlog: F2-06 a
F2-10. Decisiones en [ADR-012](decisions/ADR-012.md).

### Trabajo completado

- **Servidor** (migración `0004`: proveedores, compras, líneas de compra y gastos; permiso
  `cash.*` para administradores). Operaciones nuevas en `POST /sync/push`:
  - `purchase.receive` con costo promedio ponderado; `purchase.void`; `supplier.upsert`;
  - `inventory.count`: "conté X a la hora T", con aviso si otro celular movió el producto;
  - `customer.upsert`, `payment.record` (abono) y `payment.void`;
  - `sale.void` con motivo, compensación de stock y cobros, y autorización por PIN:
    - basta el PIN, sin elegir usuario;
    - 5 PIN incorrectos en 15 min bloquean ese celular;
    - el PIN se guarda enmascarado;
  - `cash.open`, `cash.close` (esperado y diferencia), `expense.record` y `expense.void`.
  - `GET /sync/changes` entrega clientes con saldo, proveedores, compras, gastos y cajas, según
    los permisos.
- **App** (esquema local v3, con migración desde v2 y desde v1):
  - casos de uso en `operations_repository.dart`;
  - anulación "por confirmar";
  - el motor deshace el efecto local de una anulación o un abono que el servidor rechaza.
- **Pantallas**:
  - "Fiado" en el cobro: cliente nuevo o existente, con adelanto opcional;
  - "Te deben" con abonos;
  - "Ventas de hoy" con anular: la vendedora escribe el PIN de la dueña;
  - Caja (abrir, cerrar y ver la diferencia);
  - Gastos (solo dueño o administrador);
  - en Productos, "Llegó mercadería" y "Contar" (solo dueño o administrador).

### Evidencia

| Verificación | Resultado real |
|---|---|
| API: ruff, formato, mypy, import-linter | Sin errores; 55 archivos; 4/4 contratos |
| API: `pytest` | **136 passed** (15 nuevas en `test_operations_api.py`) |
| Costo promedio (US-E-01) | 18.7692 en el caso de la historia; el stock negativo no distorsiona el promedio |
| Conteo con venta concurrente de otro celular | Diferencia −2 calculada a la hora del conteo; stock final 10; aviso de revisión |
| Anulación con PIN | Funciona con solo el PIN; tras 5 PIN incorrectos ni el PIN correcto pasa; el PIN no queda en `sync_events` |
| App: `dart format` / `flutter analyze` | Sin cambios / sin problemas |
| App: `flutter test` | **71 passed**, 4 omitidas (las de integración, sin API) |
| Letra al 200 % (fiado, stock, caja) | Sin desbordes |
| Migraciones locales v1 → v3 y v2 → v3 | Ventas, cola y estado conservados |
| **Contrato app ⇄ API real** (`tools/e2e_api_contract.sh`) | **4 passed**. Recorrido: compra → caja → fiado → abono → gasto → cierre → conteo; el servidor calcula el mismo esperado que el celular (66.50); PIN incorrecto rechazado y revertido en el celular; PIN correcto confirma la anulación y devuelve el stock |
| Pruebas de mutación | Quitar la reversión de anulaciones en el motor hace fallar `operations_test.dart`; las salvaguardas del servidor también se verificaron (detectadas) |
| Docs / esquema de Fase 0 | 14/14 obligatorios, 138 enlaces / aserciones OK |

### Problemas encontrados y corregidos

1. **Contrato**: la app enviaba `inventory.count` con `entity_type` `stock_count` y el servidor
   espera `inventory_movement`. Solo lo detectó la prueba contra la API real; se corrigió y se
   agregó una aserción en las pruebas unitarias.
2. **Diseño de la autorización**: el celular de la vendedora no conoce el `user_id` de la dueña. El
   servidor ahora acepta solo el PIN y bloquea tras 5 intentos fallidos (ADR-012, TH-23).
3. La pestaña "Más" era una lista perezosa: las opciones fuera de pantalla no existían. Ahora es una
   columna con desplazamiento, la misma corrección que en 2.2.
4. Referencias a historias de usuario equivocadas en comentarios: caja y gastos son US-K y el
   conteo es US-F-04. Corregidas.
5. Al crear la migración `0004` quedaron líneas sobrantes al reemplazar la tupla de tablas.
   Corregido antes de ejecutar.

### Riesgos y pendientes

- Una anulación hecha sin conexión por la vendedora queda "por confirmar" hasta que haya red (a
  propósito).
- Si la venta tenía factura o boleta electrónica, la anulación deberá exigir una nota de crédito.
  Queda para la Fase 4; hoy no se emiten comprobantes.
- Pendientes en la app:
  - pantallas de proveedores y de compras "por pagar";
  - estado de cuenta por WhatsApp;
  - kardex y alertas de stock bajo;
  - pantalla "Requiere atención" con el detalle de cada rechazo.

### No verificado en este entorno

- Uso en un Android físico o emulador (no hay SDK de Android aquí; la CI compila el APK).

---

## 2026-12-14 — Fase 2, incremento 2.2: la app vende y sincroniza

Rama `fase-2/app-venta` (parte de `fase-2/nucleo-sync`; PR #1–#3 aún sin merge). Backlog: F2-02,
F2-04 y F2-05 en la app. Decisiones en [ADR-011](decisions/ADR-011.md).

### Trabajo completado

- **Esquema local v2** (Drift): catálogo, variantes, stock, ventas, líneas y cobros, con migración
  desde v1 que conserva la cola y el estado.
- **Casos de uso**:
  - *Crear producto* y *completar venta* escriben el dato y su operación en una transacción.
  - La venta calcula con `money.dart` (los mismos vectores que el servidor), numera
    `D###-######`, descuenta el stock local (puede quedar negativo) y admite pago mixto.
- **Motor de sincronización**:
  - envío por lotes en orden, con confirmación, rechazo visible o reintento por operación;
  - backoff exponencial con *jitter* y recuperación tras un cierre abrupto;
  - recepción con cursor solo si el envío terminó bien.
- **Pantallas** (pestañas Vender, Productos y Más):
  - venta rápida en 3 toques, "me pagó con…" con vuelto, Yape o Plin con n.° de operación;
  - alta rápida de productos (solo dueño o administrador);
  - resumen de hoy e indicador de sincronización siempre visible.

### Evidencia

| Verificación | Resultado real |
|---|---|
| App: `flutter analyze` estricto / `dart format` | Sin problemas / sin cambios |
| App: `flutter test` | **53 passed**, 3 omitidas (las de integración, sin API) |
| Venta rápida (prueba de widgets, sin internet) | **3 toques** desde el producto hasta la venta registrada (meta O2) |
| Letra al 200 % en pantalla de 360 px | Venta completa sin desbordes (RNF-11) |
| Migración local v1 → v2 | Cola y estado conservados; la secuencia sigue sin huecos |
| Motor: sin red, respuesta perdida, cierre abrupto, rechazos | Nada se pierde ni se duplica; el backoff se respeta |
| **Contrato app ⇄ API real** (`tools/e2e_api_contract.sh`) | **3 passed**: dos celulares venden y sincronizan; el servidor acepta los importes calculados por la app; stock consolidado −1 en ambos; sin duplicados |
| API: lint, mypy, import-linter, pytest | Sin errores; 4/4 contratos; **121 passed** |
| Docs / esquema de Fase 0 | 14/14 obligatorios, 136 enlaces / 41/41 |

### Problemas encontrados y corregidos

1. **Desborde real en la tarjeta del producto**: el precio y el stock no cabían en una fila. Lo
   detectó la prueba de widgets.
2. **Desbordes con letra al 200 %**: en la grilla de venta (altura fija), en la fila de producto
   (precio a la derecha) y en la tarjeta de sincronización. Ahora la grilla escala con la letra y
   las filas usan columnas.
3. El analizador de Dart interpretó `zero ? [...]` como un acceso por índice con null-safety: se
   reescribió con `if`/`else`.
4. Se eliminó lógica muerta en el motor (`applyStock` nunca llegaba como `false`).

### No verificado en este entorno

- Uso en un Android físico o emulador (no hay SDK de Android aquí; la CI compila el APK).
- Sincronización en segundo plano con la app cerrada (no implementada todavía).

---

## 2026-12-04 — Fase 2, incremento 2.1: dinero compartido, migración 0003 y servidor de sincronización

Rama `fase-2/nucleo-sync` (parte de `fase-1/incremento-2`). Backlog: F2-01, F2-03 y la parte de
servidor de F2-04, F2-05, F2-06 y F2-13.

### Trabajo completado

- **Vectores de dinero** (`shared/money_vectors.json`, 260 casos con bordes de redondeo, cantidades
  fraccionarias, descuentos y tasa cero). La implementación en Dart (`lib/core/money.dart`) y la de
  Python los reproducen exactamente.
- **Migración 0003**: catálogo, inventario, clientes, caja, ventas, cobros y tablas de sincronización,
  copiadas del borrador validado, con RLS y sin `DELETE` para la aplicación.
- **Servidor de sincronización** (`POST /v1/sync/push`, `GET /v1/sync/changes`):
  - una transacción por operación, con bloqueo por dispositivo;
  - idempotencia por `op_id` y hash del contenido;
  - detección de `device_seq` repetido;
  - permisos por operación y validaciones dentro de un *savepoint*;
  - los rechazos se recuerdan, para que un reenvío obtenga la misma respuesta.
- **Operaciones**: `product.upsert` (con stock inicial y conflictos por campo: precio por rango de rol,
  resto por fecha), `sale.complete` (recalcula cada línea y exige coincidencia exacta; nunca rechaza
  por stock; aviso de precio distinto; fiado con cliente) e `inventory.adjust` (delta con motivo).
- **Pull** con cursor y paginación; la vendedora no recibe costos ni ventas ajenas.

### Evidencia

| Verificación | Resultado real |
|---|---|
| API: ruff, formato, mypy estricto (48 archivos), import-linter | Sin errores; 4/4 contratos (capas: sync > ventas > catálogo > inventario\\|clientes > negocios > identidad > auditoría) |
| API: pytest con PostgreSQL 16.15 | **121 passed** (18 de sincronización, 8 de restricciones de ventas portadas de la Fase 0, 1 de vectores) |
| Mutaciones (sin idempotencia / sin recálculo de líneas / precio con "última escritura gana") | Fallaron 4, 1 y 1 pruebas respectivamente; código restaurado |
| Mini caos: 2 dispositivos, lotes reenviados 1–3 veces y desordenados | Cada venta existe una sola vez; stock = kardex = inicial − vendido |
| App: `flutter test` | **29 passed**, 2 omitidas (incluye los vectores de dinero en Dart) |
| `tools/e2e_api_contract.sh` / `check_schema.sh` | 2 passed / 41/41 |
| CI del PR #2 (incremento 2) | **6/6 en verde, incluido el APK de depuración de Android** |

### Problemas encontrados

1. El inventario dependía del catálogo y el catálogo del inventario (stock inicial): se cortó la
   dependencia del inventario con una consulta SQL directa, respetando las capas.
2. Una de las mutaciones no se aplicó en el primer intento (sangría incorrecta en el patrón de
   `sed`), y por eso "sobrevivió". Se repitió con el patrón correcto y la prueba falló, como debía.

### Pendiente en la Fase 2

App: catálogo local, venta rápida con cobro y motor de sincronización (incremento 2.2). Después:
compras, conteos, fiado, anulaciones, caja y gastos (2.3), y la batería de caos completa (2.4).

---

## 2026-12-04 — Fase 1, incremento 2: autenticación, permisos, negocios y app Flutter

Rama `fase-1/incremento-2` (parte de `fase-1/fundamentos`, PR #1 aún sin merge). Backlog: F1-06 a
F1-13. Decisiones en [ADR-010](decisions/ADR-010.md).

### Trabajo completado

- **Migración 0002**: códigos de verificación y tokens de refresco (solo hashes), invitaciones con
  RLS, y dos funciones `SECURITY DEFINER` acotadas (membresías de un usuario, invitación por código).
- **Autenticación** (F1-07): código por WhatsApp/SMS con proveedor falso en `local`/`test`, intentos
  y límites persistidos, JWT de 15 min, refresh rotativo con detección de reutilización y cierre de
  sesión.
- **Autorización** (F1-08): cada endpoint declara `public`, `authenticated` o `requires(permiso)`;
  `requires` verifica membresía, negocio y dispositivo en cada petición.
- **Negocios y miembros** (F1-09): creación idempotente (local principal, membresía de dueño y
  dispositivo), cambio de negocio, invitaciones por código, revocación de miembros y dispositivos,
  protección del último dueño, PIN (scrypt) y auditoría de cada operación (F1-13).
- **App Flutter** (F1-10 a F1-12): proyecto *feature-first* con Riverpod; primer uso completo
  (celular → código → nombre → rubro → PIN → inicio); arranque y desbloqueo sin conexión con PIN
  local; espera creciente tras 5 PIN fallidos; base local **cifrada** (SQLite3MultipleCiphers) con
  cola `outbox` atómica y recuperación de envíos interrumpidos.
- **CI**: jobs nuevos para la app (formato, análisis, pruebas), contrato app ⇄ API real y
  compilación del APK de depuración.

### Evidencia

| Verificación | Resultado real |
|---|---|
| API: `make lint` | ruff y formato sin errores; mypy estricto sin problemas (31 archivos); import-linter 4/4 contratos |
| API: `pytest` con PostgreSQL 16.15 | **94 passed** |
| Pruebas de mutación manuales (desactivar la verificación de dispositivo revocado y la del último dueño) | Las 2 pruebas correspondientes **fallaron**, como debían; código restaurado |
| App: `dart format` + `flutter analyze` (strict-casts, strict-raw-types) | Sin cambios ni problemas |
| App: `flutter test` (Flutter 3.50.1) | **26 passed**, 2 omitidas (las de integración, sin API) |
| Cifrado local con la biblioteca nativa real | El archivo no contiene texto en claro; no abre sin la clave ni con una equivocada |
| `tools/e2e_api_contract.sh`: el cliente HTTP de la app contra la API real + PostgreSQL | **2 passed**: primer uso completo (incluida la renovación automática del token vencido) y unión de una vendedora por invitación |
| `actionlint` del workflow con los 3 jobs nuevos | Sin errores |
| `tools/check_docs.sh` / `check_schema.sh` / `check_diagrams.sh` | 14/14 obligatorios, 134 enlaces / 41/41 aserciones / 15/15 diagramas |

### No verificado en este entorno

- **Compilar el APK y ejecutar la app en un Android real o en un emulador**: no hay SDK de Android
  aquí. Lo cubre el job `android` de la CI, que correrá en el próximo PR. El cifrado se probó con la
  misma biblioteca para Linux, no en Android.
- Envío real de códigos por SMS o WhatsApp: proveedor pendiente (Q4).

### Problemas encontrados y corregidos

1. FastAPI 0.165 guarda los routers incluidos como `_IncludedRouter`: la prueba de autorización
   recorre `original_router` para ver todas las rutas.
2. Los servicios importan `AppError` (que depende de FastAPI): el contrato de import-linter se
   limitó a importaciones directas.
3. `sqlite3_flutter_libs` y `sqlcipher_flutter_libs` están en fin de vida: el cifrado se configura con
   los *hooks* de `package:sqlite3` 3.x (ADR-010).
4. En Flutter 3.50, Material es el paquete `material_ui`.
5. `TextTheme.apply(fontSizeFactor)` falla con el tema base sin tamaños: se quitó; el tamaño sigue la
   configuración de accesibilidad del sistema.
6. `ListView` no construía los campos fuera de pantalla (el campo del nombre del negocio): los pasos
   usan `SingleChildScrollView`, que además deja todo el formulario al alcance de TalkBack.
7. Los *streams* de Drift cuelgan las pruebas de widgets (reloj simulado): en esas pruebas se
   reemplaza el contador de pendientes, que se prueba con la base real en `outbox_test.dart`.
8. La plantilla de Android no tenía permiso de internet en release: se añadió, junto con
   `allowBackup="false"` y HTTP sin cifrar solo en la build de depuración.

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
