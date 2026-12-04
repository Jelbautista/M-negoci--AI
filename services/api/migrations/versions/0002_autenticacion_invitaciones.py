"""Autenticación (códigos OTP, tokens de refresco) e invitaciones a negocios.

* ``otp_challenges`` y ``refresh_tokens`` son tablas de plataforma (no pertenecen a un negocio).
  Solo guardan **hashes**: ni el código ni el token se almacenan en claro.
* ``business_invitations`` pertenece a un negocio (RLS).
* Dos funciones ``SECURITY DEFINER`` permiten, de forma acotada y auditable, lo que RLS impide por
  diseño: listar las membresías de un usuario en todos sus negocios (para elegir negocio) y canjear
  una invitación de un negocio del que el usuario todavía no es miembro. Ver ADR-010.

Revision ID: 0002
Revises: 0001
Create Date: 2026-12-04
"""

import os
from collections.abc import Sequence

from alembic import op

revision: str = "0002"
down_revision: str | None = "0001"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None

UPGRADE_SQL = r"""
CREATE TABLE otp_challenges (
  id           uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  phone_e164   text NOT NULL CONSTRAINT ck_otp_challenges_phone CHECK (phone_e164 ~ '^\+[1-9][0-9]{7,14}$'),
  channel      text NOT NULL CONSTRAINT ck_otp_challenges_channel CHECK (channel IN ('sms', 'whatsapp')),
  code_hash    text NOT NULL,
  attempts     smallint NOT NULL DEFAULT 0 CONSTRAINT ck_otp_challenges_attempts CHECK (attempts >= 0),
  max_attempts smallint NOT NULL DEFAULT 5,
  expires_at   timestamptz NOT NULL,
  consumed_at  timestamptz,
  request_ip   inet,
  created_at   timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX ix_otp_challenges_phone_created ON otp_challenges (phone_e164, created_at DESC);
CREATE INDEX ix_otp_challenges_ip_created ON otp_challenges (request_ip, created_at DESC);

CREATE TABLE refresh_tokens (
  id          uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  family_id   uuid NOT NULL,
  user_id     uuid NOT NULL CONSTRAINT fk_refresh_tokens_user_id_users REFERENCES users (id) ON DELETE RESTRICT,
  device_id   uuid NOT NULL,
  business_id uuid CONSTRAINT fk_refresh_tokens_business_id_businesses
                REFERENCES businesses (id) ON DELETE RESTRICT,
  token_hash  text NOT NULL CONSTRAINT uq_refresh_tokens_token_hash UNIQUE,
  issued_at   timestamptz NOT NULL DEFAULT now(),
  expires_at  timestamptz NOT NULL,
  used_at     timestamptz,
  revoked_at  timestamptz,
  revoke_reason text
);
CREATE INDEX ix_refresh_tokens_family ON refresh_tokens (family_id);
CREATE INDEX ix_refresh_tokens_device ON refresh_tokens (device_id) WHERE revoked_at IS NULL;

CREATE TABLE business_invitations (
  id          uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  business_id uuid NOT NULL CONSTRAINT fk_business_invitations_business_id_businesses
                REFERENCES businesses (id) ON DELETE RESTRICT,
  role_id     uuid NOT NULL CONSTRAINT fk_business_invitations_role_id_roles
                REFERENCES roles (id) ON DELETE RESTRICT,
  code_hash   text NOT NULL CONSTRAINT uq_business_invitations_code_hash UNIQUE,
  invited_by  uuid NOT NULL CONSTRAINT fk_business_invitations_invited_by_users
                REFERENCES users (id) ON DELETE RESTRICT,
  expires_at  timestamptz NOT NULL,
  accepted_by uuid CONSTRAINT fk_business_invitations_accepted_by_users REFERENCES users (id) ON DELETE RESTRICT,
  accepted_at timestamptz,
  revoked_at  timestamptz,
  created_at  timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT ck_business_invitations_accepted CHECK ((accepted_by IS NULL) = (accepted_at IS NULL))
);
ALTER TABLE business_invitations ENABLE ROW LEVEL SECURITY;
ALTER TABLE business_invitations FORCE ROW LEVEL SECURITY;
CREATE POLICY tenant_isolation ON business_invitations
  USING (business_id = nullif(current_setting('app.business_id', true), '')::uuid)
  WITH CHECK (business_id = nullif(current_setting('app.business_id', true), '')::uuid);

-- Membresías de un usuario en todos sus negocios (para /me y para cambiar de negocio).
CREATE FUNCTION user_memberships(p_user_id uuid)
RETURNS TABLE (membership_id uuid, business_id uuid, business_name text, business_status text,
               role_code text, permissions text[], membership_status text, has_pin boolean)
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public, pg_temp AS $$
  SELECT m.id, b.id, coalesce(b.trade_name, b.legal_name), b.status, r.code, r.permissions, m.status,
         m.pin_hash IS NOT NULL
    FROM memberships m
    JOIN businesses b ON b.id = m.business_id
    JOIN roles r ON r.id = m.role_id
   WHERE m.user_id = p_user_id
   ORDER BY b.created_at
$$;

-- Busca una invitación vigente por hash de código (el invitado aún no tiene contexto del negocio).
CREATE FUNCTION find_open_invitation(p_code_hash text)
RETURNS TABLE (invitation_id uuid, business_id uuid, role_id uuid)
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public, pg_temp AS $$
  SELECT i.id, i.business_id, i.role_id
    FROM business_invitations i
   WHERE i.code_hash = p_code_hash
     AND i.accepted_at IS NULL AND i.revoked_at IS NULL AND i.expires_at > now()
$$;

REVOKE ALL ON FUNCTION user_memberships(uuid) FROM PUBLIC;
REVOKE ALL ON FUNCTION find_open_invitation(text) FROM PUBLIC;
"""

GRANTS_SQL = """
DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = '{role}') THEN
    EXECUTE 'GRANT SELECT, INSERT, UPDATE ON otp_challenges, refresh_tokens, business_invitations TO {role}';
    EXECUTE 'GRANT EXECUTE ON FUNCTION user_memberships(uuid), find_open_invitation(text) TO {role}';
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
    op.execute(GRANTS_SQL.format(role=_app_role()))


def downgrade() -> None:
    op.execute(
        """
        DROP FUNCTION find_open_invitation(text);
        DROP FUNCTION user_memberships(uuid);
        DROP TABLE business_invitations;
        DROP TABLE refresh_tokens;
        DROP TABLE otp_challenges;
        """
    )
