# App MiNegocio (Flutter)

App Android *offline-first* del comerciante. Arquitectura en
[docs/architecture/SYSTEM_ARCHITECTURE.md](../../docs/architecture/SYSTEM_ARCHITECTURE.md) §4 y
decisiones en [ADR-010](../../docs/decisions/ADR-010.md).

## Qué hace hoy (Fase 1, incremento 2)

Primer uso completo: celular → código → nombre → rubro y nombre del negocio → PIN → inicio.
Después del primer ingreso, la app abre **sin conexión** con el PIN local. Base local cifrada con
cola de operaciones pendientes (`outbox`) lista para el motor de sincronización de la Fase 2.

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
    db/        Drift: outbox, contadores, estado; apertura cifrada (sqlite3mc)
  features/
    auth/      controlador de sesión (Riverpod) y pantallas del primer uso
    home/      inicio provisional
test/
  integration/ contrato con la API real (se omite sin MINEGOCIO_E2E_API)
```
