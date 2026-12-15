"""Proveedores, compras y gastos (Fase 2, incremento 2.3).

Fuente: secciones E y K (gastos) de db/phase0/schema_draft.sql, copiadas tal cual (ADR-009), con
RLS y permisos del rol de aplicación sin DELETE. Las compras y los gastos se corrigen anulándolos con
motivo, nunca borrándolos (ADR-008).

Revision ID: 0004
Revises: 0003
Create Date: 2026-12-15
"""

import os
from collections.abc import Sequence

from alembic import op

revision: str = "0004"
down_revision: str | None = "0003"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None

TABLES = ("suppliers", "purchases", "purchase_items", "expenses")

DRAFT_SQL = r"""
-- E. Proveedores y compras ------------------------------------------------------------------
CREATE TABLE suppliers (
  id          uuid PRIMARY KEY,
  business_id uuid NOT NULL REFERENCES businesses (id) ON DELETE RESTRICT,
  name        text NOT NULL,
  doc_type    text NOT NULL DEFAULT 'NONE' CHECK (doc_type IN ('RUC', 'DNI', 'NONE')),
  doc_number  text,
  phone       text,
  version     integer NOT NULL DEFAULT 1,
  archived_at timestamptz,
  created_at  timestamptz NOT NULL DEFAULT now(),
  updated_at  timestamptz NOT NULL DEFAULT now(),
  UNIQUE (business_id, id),
  CHECK (doc_type = 'NONE' OR doc_number IS NOT NULL),
  CHECK (doc_type <> 'RUC' OR doc_number ~ '^[0-9]{11}$'),
  CHECK (doc_type <> 'DNI' OR doc_number ~ '^[0-9]{8}$')
);

CREATE TABLE purchases (
  id                   uuid PRIMARY KEY,
  business_id          uuid NOT NULL REFERENCES businesses (id) ON DELETE RESTRICT,
  establishment_id     uuid NOT NULL,
  supplier_id          uuid,
  device_id            uuid,
  status               text NOT NULL CHECK (status IN ('received', 'voided')),
  supplier_doc_kind    text CHECK (supplier_doc_kind IN ('factura', 'boleta', 'guia', 'nota', 'ninguno')),
  supplier_doc_ref     text,               -- serie-número del comprobante del proveedor
  purchase_date        date NOT NULL,
  total                numeric(14,2) NOT NULL CHECK (total >= 0),
  payment_status       text NOT NULL DEFAULT 'paid' CHECK (payment_status IN ('paid', 'pending', 'partial')),
  notes                text,
  created_by           uuid NOT NULL REFERENCES users (id) ON DELETE RESTRICT,
  received_at          timestamptz NOT NULL,
  voided_at            timestamptz,
  void_reason          text,
  created_at           timestamptz NOT NULL DEFAULT now(),
  updated_at           timestamptz NOT NULL DEFAULT now(),
  UNIQUE (business_id, id),
  FOREIGN KEY (business_id, establishment_id) REFERENCES establishments (business_id, id) ON DELETE RESTRICT,
  FOREIGN KEY (business_id, supplier_id) REFERENCES suppliers (business_id, id) ON DELETE RESTRICT,
  FOREIGN KEY (business_id, device_id) REFERENCES devices (business_id, id) ON DELETE RESTRICT,
  CHECK (status <> 'voided' OR (voided_at IS NOT NULL AND void_reason IS NOT NULL))
);

CREATE TABLE purchase_items (
  id          uuid PRIMARY KEY,
  business_id uuid NOT NULL REFERENCES businesses (id) ON DELETE RESTRICT,
  purchase_id uuid NOT NULL,
  variant_id  uuid NOT NULL,
  quantity    numeric(14,3) NOT NULL CHECK (quantity > 0),
  unit_cost   numeric(14,4) NOT NULL CHECK (unit_cost >= 0),
  line_total  numeric(14,2) NOT NULL CHECK (line_total >= 0),
  UNIQUE (business_id, id),
  FOREIGN KEY (business_id, purchase_id) REFERENCES purchases (business_id, id) ON DELETE RESTRICT,
  FOREIGN KEY (business_id, variant_id) REFERENCES product_variants (business_id, id) ON DELETE RESTRICT
);
CREATE INDEX purchase_items_purchase_idx ON purchase_items (purchase_id);

-- K. Gastos ---------------------------------------------------------------------------------
CREATE TABLE expenses (
  id               uuid PRIMARY KEY,
  business_id      uuid NOT NULL REFERENCES businesses (id) ON DELETE RESTRICT,
  establishment_id uuid NOT NULL,
  cash_session_id  uuid,
  supplier_id      uuid,
  device_id        uuid,
  category         text NOT NULL CHECK (category ~ '^[a-z_]{3,40}$'),
  description      text,
  amount           numeric(14,2) NOT NULL CHECK (amount > 0),
  payment_method   text NOT NULL CHECK (payment_method IN ('cash', 'yape', 'plin', 'card', 'transfer', 'other')),
  occurred_at      timestamptz NOT NULL,
  receipt_image_key text,
  status           text NOT NULL DEFAULT 'recorded' CHECK (status IN ('recorded', 'voided')),
  void_reason      text,
  created_by       uuid NOT NULL REFERENCES users (id) ON DELETE RESTRICT,
  op_id            uuid NOT NULL,
  created_at       timestamptz NOT NULL DEFAULT now(),
  UNIQUE (business_id, id),
  FOREIGN KEY (business_id, establishment_id) REFERENCES establishments (business_id, id) ON DELETE RESTRICT,
  FOREIGN KEY (business_id, cash_session_id) REFERENCES cash_sessions (business_id, id) ON DELETE RESTRICT,
  FOREIGN KEY (business_id, supplier_id) REFERENCES suppliers (business_id, id) ON DELETE RESTRICT,
  FOREIGN KEY (business_id, device_id) REFERENCES devices (business_id, id) ON DELETE RESTRICT,
  CHECK (status <> 'voided' OR void_reason IS NOT NULL)
);
CREATE INDEX expenses_business_time_idx ON expenses (business_id, occurred_at DESC);
"""

EXTRA_SQL = r"""
-- El administrador también abre y cierra caja (MODULE_SPECS §0).
UPDATE roles SET permissions = array_append(permissions, 'cash.*')
 WHERE business_id IS NULL AND code = 'admin' AND NOT ('cash.*' = ANY (permissions));

-- Medio con que se pagó la compra (para la caja: una compra pagada en efectivo sale de la caja).
ALTER TABLE purchases ADD COLUMN payment_method text
  CHECK (payment_method IS NULL OR payment_method IN ('cash', 'yape', 'plin', 'card', 'transfer', 'other'));
CREATE INDEX ix_purchases_business_date ON purchases (business_id, purchase_date DESC);
CREATE INDEX ix_suppliers_business_name ON suppliers (business_id, lower(name)) WHERE archived_at IS NULL;
"""

RLS_SQL = """
ALTER TABLE {t} ENABLE ROW LEVEL SECURITY;
ALTER TABLE {t} FORCE ROW LEVEL SECURITY;
CREATE POLICY tenant_isolation ON {t}
  USING (business_id = nullif(current_setting('app.business_id', true), '')::uuid)
  WITH CHECK (business_id = nullif(current_setting('app.business_id', true), '')::uuid);
"""

GRANTS_SQL = """
DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = '{role}') THEN
    EXECUTE 'GRANT SELECT, INSERT, UPDATE ON {tables} TO {role}';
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
    op.execute(DRAFT_SQL)
    op.execute(EXTRA_SQL)
    for table in TABLES:
        op.execute(RLS_SQL.format(t=table))
    op.execute(GRANTS_SQL.format(role=_app_role(), tables=", ".join(TABLES)))


def downgrade() -> None:
    op.execute(
        "UPDATE roles SET permissions = array_remove(permissions, 'cash.*')"
        " WHERE business_id IS NULL AND code = 'admin'"
    )
    for table in reversed(TABLES):
        op.execute(f"DROP TABLE {table}")
