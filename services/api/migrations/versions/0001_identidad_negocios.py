"""Identidad, negocios, establecimientos, membresías, dispositivos y auditoría.

Fuente: db/phase0/schema_draft.sql (validado con 41 aserciones en Fase 0). La DDL se escribe
explícitamente (ADR-009): restricciones CHECK, índices parciales, triggers y RLS son parte del
diseño y no se dejan a la autogeneración. Los modelos SQLAlchemy reflejan estas tablas y una prueba
de deriva verifica que coincidan.

Revision ID: 0001
Revises:
Create Date: 2026-12-03
"""

import os
from collections.abc import Sequence

from alembic import op

revision: str = "0001"
down_revision: str | None = None
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None

TENANT_TABLES = ("establishments", "memberships", "devices")

UPGRADE_SQL = r"""
-- Funciones de soporte -------------------------------------------------------------------------
CREATE FUNCTION forbid_mutation() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  RAISE EXCEPTION 'tabla % es append-only: % no permitido', TG_TABLE_NAME, TG_OP
    USING ERRCODE = 'MN001';
END $$;

CREATE FUNCTION touch_updated_at() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  NEW.updated_at := now();
  RETURN NEW;
END $$;

-- A. Identidad ---------------------------------------------------------------------------------
CREATE TABLE users (
  id                uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  phone_e164        text NOT NULL,
  email             text,
  full_name         text NOT NULL CONSTRAINT ck_users_full_name_len
                      CHECK (length(btrim(full_name)) BETWEEN 1 AND 120),
  status            text NOT NULL DEFAULT 'active'
                      CONSTRAINT ck_users_status CHECK (status IN ('active', 'locked', 'deleted')),
  platform_role     text CONSTRAINT ck_users_platform_role
                      CHECK (platform_role IN ('support', 'platform_admin')),
  phone_verified_at timestamptz,
  created_at        timestamptz NOT NULL DEFAULT now(),
  updated_at        timestamptz NOT NULL DEFAULT now(),
  deleted_at        timestamptz,
  CONSTRAINT ck_users_phone_format CHECK (phone_e164 ~ '^\+[1-9][0-9]{7,14}$'),
  CONSTRAINT ck_users_email_format CHECK (email IS NULL OR email ~ '^[^@\s]+@[^@\s]+\.[^@\s]+$')
);
CREATE UNIQUE INDEX uq_users_phone_active ON users (phone_e164) WHERE deleted_at IS NULL;
CREATE UNIQUE INDEX uq_users_email_active ON users (lower(email))
  WHERE email IS NOT NULL AND deleted_at IS NULL;
CREATE TRIGGER users_touch BEFORE UPDATE ON users FOR EACH ROW EXECUTE FUNCTION touch_updated_at();

CREATE TABLE roles (
  id          uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  business_id uuid,
  code        text NOT NULL CONSTRAINT ck_roles_code_format CHECK (code ~ '^[a-z_]{3,32}$'),
  name        text NOT NULL,
  permissions text[] NOT NULL DEFAULT '{}',
  is_system   boolean NOT NULL DEFAULT false,
  created_at  timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT uq_roles_business_id_code UNIQUE NULLS NOT DISTINCT (business_id, code)
);

-- B. Negocios ----------------------------------------------------------------------------------
CREATE TABLE businesses (
  id            uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  legal_name    text NOT NULL CONSTRAINT ck_businesses_legal_name_len
                  CHECK (length(btrim(legal_name)) BETWEEN 1 AND 200),
  trade_name    text,
  ruc           char(11) CONSTRAINT ck_businesses_ruc_format CHECK (ruc ~ '^(10|15|17|20)[0-9]{9}$'),
  tax_regime    text NOT NULL DEFAULT 'UNKNOWN' CONSTRAINT ck_businesses_tax_regime
                  CHECK (tax_regime IN ('NRUS', 'RER', 'RMT', 'GENERAL', 'UNKNOWN')),
  business_type text NOT NULL CONSTRAINT ck_businesses_business_type
                  CHECK (business_type ~ '^[a-z_]{3,40}$'),
  currency      char(3) NOT NULL DEFAULT 'PEN' CONSTRAINT ck_businesses_currency CHECK (currency = 'PEN'),
  timezone      text NOT NULL DEFAULT 'America/Lima',
  allow_negative_stock boolean NOT NULL DEFAULT true,
  status        text NOT NULL DEFAULT 'active' CONSTRAINT ck_businesses_status
                  CHECK (status IN ('active', 'suspended', 'closed')),
  created_by    uuid NOT NULL CONSTRAINT fk_businesses_created_by_users
                  REFERENCES users (id) ON DELETE RESTRICT,
  created_at    timestamptz NOT NULL DEFAULT now(),
  updated_at    timestamptz NOT NULL DEFAULT now()
);
CREATE UNIQUE INDEX uq_businesses_ruc_open ON businesses (ruc) WHERE ruc IS NOT NULL AND status <> 'closed';
CREATE TRIGGER businesses_touch BEFORE UPDATE ON businesses
  FOR EACH ROW EXECUTE FUNCTION touch_updated_at();

ALTER TABLE roles ADD CONSTRAINT fk_roles_business_id_businesses
  FOREIGN KEY (business_id) REFERENCES businesses (id) ON DELETE RESTRICT;

CREATE TABLE establishments (
  id               uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  business_id      uuid NOT NULL CONSTRAINT fk_establishments_business_id_businesses
                     REFERENCES businesses (id) ON DELETE RESTRICT,
  name             text NOT NULL,
  address          text,
  ubigeo           char(6) CONSTRAINT ck_establishments_ubigeo CHECK (ubigeo ~ '^[0-9]{6}$'),
  sunat_annex_code char(4) CONSTRAINT ck_establishments_annex CHECK (sunat_annex_code ~ '^[0-9]{4}$'),
  is_main          boolean NOT NULL DEFAULT false,
  archived_at      timestamptz,
  created_at       timestamptz NOT NULL DEFAULT now(),
  updated_at       timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT uq_establishments_business_id_id UNIQUE (business_id, id)
);
CREATE UNIQUE INDEX uq_establishments_one_main ON establishments (business_id) WHERE is_main;
CREATE TRIGGER establishments_touch BEFORE UPDATE ON establishments
  FOR EACH ROW EXECUTE FUNCTION touch_updated_at();

CREATE TABLE memberships (
  id               uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  business_id      uuid NOT NULL CONSTRAINT fk_memberships_business_id_businesses
                     REFERENCES businesses (id) ON DELETE RESTRICT,
  user_id          uuid NOT NULL CONSTRAINT fk_memberships_user_id_users
                     REFERENCES users (id) ON DELETE RESTRICT,
  role_id          uuid NOT NULL CONSTRAINT fk_memberships_role_id_roles
                     REFERENCES roles (id) ON DELETE RESTRICT,
  establishment_id uuid,
  status           text NOT NULL DEFAULT 'active' CONSTRAINT ck_memberships_status
                     CHECK (status IN ('invited', 'active', 'revoked')),
  pin_hash         text,
  created_at       timestamptz NOT NULL DEFAULT now(),
  updated_at       timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT uq_memberships_business_id_id UNIQUE (business_id, id),
  CONSTRAINT uq_memberships_business_id_user_id UNIQUE (business_id, user_id),
  CONSTRAINT fk_memberships_establishment_same_business FOREIGN KEY (business_id, establishment_id)
    REFERENCES establishments (business_id, id) ON DELETE RESTRICT
);
CREATE INDEX ix_memberships_user_id ON memberships (user_id);
CREATE TRIGGER memberships_touch BEFORE UPDATE ON memberships
  FOR EACH ROW EXECUTE FUNCTION touch_updated_at();

CREATE TABLE devices (
  id            uuid PRIMARY KEY,
  business_id   uuid NOT NULL CONSTRAINT fk_devices_business_id_businesses
                  REFERENCES businesses (id) ON DELETE RESTRICT,
  registered_by uuid NOT NULL CONSTRAINT fk_devices_registered_by_users
                  REFERENCES users (id) ON DELETE RESTRICT,
  device_code   smallint NOT NULL CONSTRAINT ck_devices_code_range CHECK (device_code BETWEEN 1 AND 999),
  name          text NOT NULL,
  platform      text NOT NULL DEFAULT 'android' CONSTRAINT ck_devices_platform
                  CHECK (platform IN ('android', 'ios', 'web')),
  app_version   text,
  status        text NOT NULL DEFAULT 'active' CONSTRAINT ck_devices_status
                  CHECK (status IN ('active', 'revoked')),
  revoked_at    timestamptz,
  last_seen_at  timestamptz,
  last_pull_seq bigint NOT NULL DEFAULT 0,
  created_at    timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT uq_devices_business_id_id UNIQUE (business_id, id),
  CONSTRAINT uq_devices_business_id_device_code UNIQUE (business_id, device_code),
  CONSTRAINT ck_devices_revoked_at CHECK ((status = 'revoked') = (revoked_at IS NOT NULL))
);

-- Auditoría ------------------------------------------------------------------------------------
CREATE TABLE audit_logs (
  id              bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  business_id     uuid CONSTRAINT fk_audit_logs_business_id_businesses
                    REFERENCES businesses (id) ON DELETE RESTRICT,
  actor_type      text NOT NULL CONSTRAINT ck_audit_logs_actor_type
                    CHECK (actor_type IN ('user', 'system', 'support', 'ai')),
  actor_user_id   uuid CONSTRAINT fk_audit_logs_actor_user_id_users
                    REFERENCES users (id) ON DELETE RESTRICT,
  actor_device_id uuid,
  action          text NOT NULL CONSTRAINT ck_audit_logs_action CHECK (action ~ '^[a-z_]+\.[a-z_]+$'),
  entity_type     text,
  entity_id       uuid,
  before          jsonb,
  after           jsonb,
  reason          text,
  ip              inet,
  request_id      text,
  occurred_at     timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX ix_audit_logs_business_time ON audit_logs (business_id, occurred_at DESC);
CREATE INDEX ix_audit_logs_entity ON audit_logs (entity_type, entity_id);
CREATE TRIGGER audit_logs_append_only BEFORE UPDATE OR DELETE ON audit_logs
  FOR EACH ROW EXECUTE FUNCTION forbid_mutation();

-- Roles del sistema (docs/requirements/MODULE_SPECS.md §0) --------------------------------------
INSERT INTO roles (code, name, is_system, permissions) VALUES
  ('owner', 'Dueño', true, ARRAY['*']),
  ('admin', 'Administrador', true, ARRAY['catalog.*', 'inventory.*', 'sales.*', 'payments.*',
     'purchases.*', 'customers.*', 'expenses.*', 'reports.read', 'invoices.issue', 'members.manage']),
  ('cashier', 'Vendedor', true, ARRAY['catalog.read', 'sales.create', 'payments.create',
     'customers.create', 'customers.read', 'inventory.read', 'cash.operate', 'invoices.issue']),
  ('accountant', 'Contador (solo lectura)', true, ARRAY['reports.read', 'invoices.read',
     'sales.read', 'purchases.read', 'expenses.read']);
"""

RLS_SQL = """
ALTER TABLE {t} ENABLE ROW LEVEL SECURITY;
ALTER TABLE {t} FORCE ROW LEVEL SECURITY;
CREATE POLICY tenant_isolation ON {t}
  USING (business_id = nullif(current_setting('app.business_id', true), '')::uuid)
  WITH CHECK (business_id = nullif(current_setting('app.business_id', true), '')::uuid);
"""

# El rol de la aplicación nunca recibe DELETE: los datos se archivan o anulan (ADR-008).
GRANTS_SQL = """
DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = '{role}') THEN
    EXECUTE 'GRANT USAGE ON SCHEMA public TO {role}';
    EXECUTE 'GRANT SELECT, INSERT, UPDATE ON users, roles, businesses, establishments, '
            'memberships, devices TO {role}';
    EXECUTE 'GRANT SELECT, INSERT ON audit_logs TO {role}';
    EXECUTE 'GRANT USAGE ON ALL SEQUENCES IN SCHEMA public TO {role}';
  ELSE
    RAISE NOTICE 'rol de aplicación {role} no existe: se omiten los GRANT';
  END IF;
END $$;
"""


def _app_role() -> str:
    role = os.environ.get("MINEGOCIO_APP_DB_ROLE", "minegocio_app")
    if not role.replace("_", "").isalnum():
        raise ValueError("MINEGOCIO_APP_DB_ROLE inválido")
    return role


def upgrade() -> None:
    op.execute(UPGRADE_SQL)
    for table in TENANT_TABLES:
        op.execute(RLS_SQL.format(t=table))
    op.execute(GRANTS_SQL.format(role=_app_role()))


def downgrade() -> None:
    op.execute(
        """
        DROP TABLE audit_logs;
        DROP TABLE devices;
        DROP TABLE memberships;
        DROP TABLE establishments;
        ALTER TABLE roles DROP CONSTRAINT fk_roles_business_id_businesses;
        DROP TABLE businesses;
        DROP TABLE roles;
        DROP TABLE users;
        DROP FUNCTION touch_updated_at();
        DROP FUNCTION forbid_mutation();
        """
    )
