# App MiNegocio (Flutter)

App Android *offline-first* del comerciante. Arquitectura en
[docs/architecture/SYSTEM_ARCHITECTURE.md](../../docs/architecture/SYSTEM_ARCHITECTURE.md) §4 y
decisiones en [ADR-010](../../docs/decisions/ADR-010.md).

## Qué hace hoy (Fase 2, incremento 2.2)

- Primer uso: celular → código → nombre → rubro y nombre del negocio → PIN → inicio. Después abre
  **sin conexión** con el PIN local.
- **Vender**: grilla de productos (favoritos primero), carrito y cobro en 3 toques (efectivo exacto),
  o "me pagó con…" con vuelto, Yape o Plin (n.° de operación). Funciona sin internet.
- **Productos**: alta rápida (nombre y precio; stock opcional). Solo dueño o administrador.
- **Más**: cuánto vendiste hoy, estado de sincronización y "Sincronizar ahora".
- **Sincronización** (ADR-011): la cola se envía 2 s después de cada venta, cada minuto y a mano; se
  reciben el catálogo, el stock consolidado y las ventas de otros celulares.

## Comandos

```bash
flutter pub get
flutter analyze                         # análisis estricto (strict-casts, strict-raw-types)
flutter test                            # unitarias, base cifrada real y flujo de pantallas
dart run build_runner build             # regenerar código de Drift tras cambiar tablas
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000   # emulador con `make up` corriendo
```

Prueba de contrato contra la API real (desde la raíz del repositorio):

```bash
TEST_DATABASE_URL=postgresql+psycopg://postgres:postgres@localhost:5432/postgres tools/e2e_api_contract.sh
```

En desarrollo, el código de verificación se consulta en `GET /v1/dev/otp?phone_e164=+51...`
(solo existe en los entornos `local` y `test`).

## Estructura

```
lib/
  core/        configuración, ids (uuid7), reglas del PIN, tema accesible
  data/
    api/       cliente HTTP (renueva el token vencido una vez), modelos del contrato
    auth/      almacén de secretos (Keystore): tokens, id de instalación, PIN, clave de la base
    db/        Drift (esquema v2): outbox, catálogo, stock, ventas, cobros; apertura cifrada (sqlite3mc)
    sync/      motor de sincronización (push, pull, backoff)
    catalog_repository.dart, sales_repository.dart   casos de uso (dato + operación en una transacción)
  features/
    auth/      controlador de sesión (Riverpod) y pantallas del primer uso
    sell/      venta rápida, cobro, productos (estado en sell_providers.dart)
    home/      pestañas Vender · Productos · Más e indicador de sincronización
test/
  integration/ contrato con la API real (se omite sin MINEGOCIO_E2E_API)
```
