#!/usr/bin/env bash
# Prueba de contrato app <-> API: levanta la API real con una base temporal migrada y ejecuta
# apps/mobile/test/integration con el cliente HTTP de la app.
#
#   TEST_DATABASE_URL=postgresql+psycopg://postgres:postgres@localhost:5432/postgres tools/e2e_api_contract.sh
#
# Requiere: uv, Flutter en el PATH y un PostgreSQL 16+ (rol con permiso para crear bases y roles).
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
: "${TEST_DATABASE_URL:?defina TEST_DATABASE_URL (superusuario de un PostgreSQL de pruebas)}"

DB="minegocio_e2e_$$"
APP_ROLE="minegocio_app_e2e"
APP_PASSWORD="e2e-only-not-a-secret"
PORT="${E2E_PORT:-8765}"
SERVER_URL="${TEST_DATABASE_URL%/*}"           # sin el nombre de base
ADMIN_DSN="${TEST_DATABASE_URL/+psycopg/}"      # libpq no entiende "+psycopg"
API_LOG="$(mktemp)"
API_PID=""

cleanup() {
  [[ -n "$API_PID" ]] && kill "$API_PID" 2>/dev/null || true
  psql -X -q "$ADMIN_DSN" -c "DROP DATABASE IF EXISTS $DB WITH (FORCE)" >/dev/null 2>&1 || true
  rm -f "$API_LOG"
}
trap cleanup EXIT

psql -X -q -v ON_ERROR_STOP=1 "$ADMIN_DSN" <<SQL
CREATE DATABASE $DB;
DO \$\$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = '$APP_ROLE') THEN
    CREATE ROLE $APP_ROLE LOGIN NOSUPERUSER NOBYPASSRLS;
  END IF;
END \$\$;
ALTER ROLE $APP_ROLE PASSWORD '$APP_PASSWORD';
SQL

cd "$ROOT/services/api"
echo "== Migrando base temporal $DB =="
MINEGOCIO_APP_DB_ROLE="$APP_ROLE" MINEGOCIO_MIGRATIONS_DATABASE_URL="$SERVER_URL/$DB" uv run -q alembic upgrade head

echo "== Levantando API en :$PORT (rol de aplicación, entorno test) =="
APP_URL="postgresql+psycopg://$APP_ROLE:$APP_PASSWORD@${SERVER_URL#*@}/$DB"
MINEGOCIO_DEPLOY_ENV=test MINEGOCIO_DATABASE_URL="$APP_URL" \
  uv run -q uvicorn app.main:app --host 127.0.0.1 --port "$PORT" >"$API_LOG" 2>&1 &
API_PID=$!
for _ in $(seq 1 50); do
  curl -fsS "http://127.0.0.1:$PORT/v1/health/ready" >/dev/null 2>&1 && break
  sleep 0.2
done
curl -fsS "http://127.0.0.1:$PORT/v1/health/ready" >/dev/null || { cat "$API_LOG"; exit 1; }

echo "== Ejecutando pruebas de contrato de la app =="
cd "$ROOT/apps/mobile"
MINEGOCIO_E2E_API="http://127.0.0.1:$PORT" flutter test test/integration --timeout 60s
