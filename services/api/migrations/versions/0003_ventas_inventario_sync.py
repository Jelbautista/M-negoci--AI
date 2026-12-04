"""Catálogo, inventario, clientes, caja, ventas, cobros y sincronización (Fase 2, incremento 2.1).

Fuente: secciones D, F, I, K (caja), G, H y M de db/phase0/schema_draft.sql, validadas en Fase 0 con
las aserciones T03–T25 (portadas a pytest en tests/test_db_sales.py). La DDL se copia tal cual
(ADR-009) y se agregan:

* columnas para resolver conflictos de edición de catálogo (SYNC_STRATEGY §5.4): fecha del cliente
  del último cambio aplicado y rango del rol que fijó el precio;
* RLS en todas las tablas nuevas y permisos del rol de aplicación sin DELETE.

Revision ID: 0003
Revises: 0002
Create Date: 2026-12-04
"""

import os
from collections.abc import Sequence

from alembic import op

revision: str = "0003"
down_revision: str | None = "0002"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None

TABLES = (
    "categories",
    "products",
    "product_variants",
    "inventory_movements",
    "stock_levels",
    "customers",
    "cash_sessions",
    "sales",
    "sale_items",
    "payments",
    "sync_events",
    "sync_changes",
)

DRAFT_SQL = r"""
-- D. Catálogo -------------------------------------------------------------------------------
CREATE TABLE categories (
  id          uuid PRIMARY KEY,
  business_id uuid NOT NULL REFERENCES businesses (id) ON DELETE RESTRICT,
  parent_id   uuid,
  name        text NOT NULL CHECK (length(btrim(name)) BETWEEN 1 AND 80),
  sort_order  integer NOT NULL DEFAULT 0,
  version     integer NOT NULL DEFAULT 1,
  archived_at timestamptz,
  created_at  timestamptz NOT NULL DEFAULT now(),
  updated_at  timestamptz NOT NULL DEFAULT now(),
  UNIQUE (business_id, id),
  FOREIGN KEY (business_id, parent_id) REFERENCES categories (business_id, id) ON DELETE RESTRICT
);
CREATE UNIQUE INDEX categories_name_uq ON categories (business_id, lower(name)) WHERE archived_at IS NULL;

CREATE TABLE products (
  id                   uuid PRIMARY KEY,
  business_id          uuid NOT NULL REFERENCES businesses (id) ON DELETE RESTRICT,
  category_id          uuid,
  name                 text NOT NULL CHECK (length(btrim(name)) BETWEEN 1 AND 160),
  description          text,
  unit_code            text NOT NULL DEFAULT 'NIU',   -- catálogo SUNAT de unidades (validar)
  igv_affectation_code char(2) NOT NULL DEFAULT '10', -- catálogo SUNAT de afectación (validar)
  tracks_stock         boolean NOT NULL DEFAULT true,
  is_favorite          boolean NOT NULL DEFAULT false, -- aparece en la grilla de venta rápida
  image_key            text,
  version              integer NOT NULL DEFAULT 1,
  archived_at          timestamptz,
  created_at           timestamptz NOT NULL DEFAULT now(),
  updated_at           timestamptz NOT NULL DEFAULT now(),
  UNIQUE (business_id, id),
  FOREIGN KEY (business_id, category_id) REFERENCES categories (business_id, id) ON DELETE RESTRICT
);
CREATE INDEX products_name_idx ON products (business_id, lower(name)) WHERE archived_at IS NULL;

CREATE TABLE product_variants (
  id          uuid PRIMARY KEY,
  business_id uuid NOT NULL REFERENCES businesses (id) ON DELETE RESTRICT,
  product_id  uuid NOT NULL,
  name        text,                     -- NULL en la variante por defecto
  sku         text,
  barcode     text CHECK (barcode IS NULL OR barcode ~ '^[0-9A-Za-z\-\.]{4,64}$'),
  attributes  jsonb NOT NULL DEFAULT '{}'::jsonb,
  sale_price  numeric(14,4) NOT NULL CHECK (sale_price >= 0),  -- incluye impuestos
  avg_cost    numeric(14,4) NOT NULL DEFAULT 0 CHECK (avg_cost >= 0),
  min_stock   numeric(14,3) CHECK (min_stock IS NULL OR min_stock >= 0),
  is_default  boolean NOT NULL DEFAULT false,
  version     integer NOT NULL DEFAULT 1,
  archived_at timestamptz,
  created_at  timestamptz NOT NULL DEFAULT now(),
  updated_at  timestamptz NOT NULL DEFAULT now(),
  UNIQUE (business_id, id),
  FOREIGN KEY (business_id, product_id) REFERENCES products (business_id, id) ON DELETE RESTRICT
);
CREATE UNIQUE INDEX variants_barcode_uq ON product_variants (business_id, barcode)
  WHERE barcode IS NOT NULL AND archived_at IS NULL;
CREATE UNIQUE INDEX variants_sku_uq ON product_variants (business_id, sku)
  WHERE sku IS NOT NULL AND archived_at IS NULL;
CREATE UNIQUE INDEX variants_one_default ON product_variants (product_id) WHERE is_default;

-- F. Inventario -----------------------------------------------------------------------------
CREATE TABLE inventory_movements (
  id               uuid PRIMARY KEY,
  business_id      uuid NOT NULL REFERENCES businesses (id) ON DELETE RESTRICT,
  establishment_id uuid NOT NULL,
  variant_id       uuid NOT NULL,
  movement_type    text NOT NULL CHECK (movement_type IN (
                     'initial', 'purchase_receipt', 'purchase_void', 'sale', 'sale_void',
                     'adjustment', 'count', 'transfer_out', 'transfer_in', 'customer_return')),
  quantity         numeric(14,3) NOT NULL CHECK (quantity <> 0),  -- con signo: + entra, - sale
  unit_cost        numeric(14,4) CHECK (unit_cost IS NULL OR unit_cost >= 0),
  source_type      text CHECK (source_type IN ('sale_item', 'purchase_item', 'adjustment', 'count', 'transfer')),
  source_id        uuid,
  reason           text,
  occurred_at      timestamptz NOT NULL,             -- reloj del dispositivo
  recorded_at      timestamptz NOT NULL DEFAULT now(), -- reloj del servidor
  device_id        uuid,
  created_by       uuid NOT NULL REFERENCES users (id) ON DELETE RESTRICT,
  op_id            uuid,
  UNIQUE (business_id, id),
  FOREIGN KEY (business_id, establishment_id) REFERENCES establishments (business_id, id) ON DELETE RESTRICT,
  FOREIGN KEY (business_id, variant_id) REFERENCES product_variants (business_id, id) ON DELETE RESTRICT,
  FOREIGN KEY (business_id, device_id) REFERENCES devices (business_id, id) ON DELETE RESTRICT,
  CHECK (movement_type NOT IN ('adjustment', 'count') OR reason IS NOT NULL),
  CHECK ((source_type IS NULL) = (source_id IS NULL))
);
-- Impide descontar dos veces la misma línea de venta/compra (idempotencia de dominio).
CREATE UNIQUE INDEX inv_mov_source_uq ON inventory_movements (source_type, source_id, movement_type)
  WHERE source_id IS NOT NULL AND source_type IN ('sale_item', 'purchase_item');
CREATE INDEX inv_mov_variant_time_idx ON inventory_movements (business_id, variant_id, occurred_at);
CREATE TRIGGER inventory_movements_append_only BEFORE UPDATE OR DELETE ON inventory_movements
  FOR EACH ROW EXECUTE FUNCTION forbid_mutation();

CREATE TABLE stock_levels (
  business_id      uuid NOT NULL REFERENCES businesses (id) ON DELETE RESTRICT,
  establishment_id uuid NOT NULL,
  variant_id       uuid NOT NULL,
  quantity         numeric(14,3) NOT NULL DEFAULT 0,  -- puede ser negativo (ventas offline concurrentes)
  last_movement_at timestamptz,
  updated_at       timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (business_id, establishment_id, variant_id),
  FOREIGN KEY (business_id, establishment_id) REFERENCES establishments (business_id, id) ON DELETE RESTRICT,
  FOREIGN KEY (business_id, variant_id) REFERENCES product_variants (business_id, id) ON DELETE RESTRICT
);

-- Proyección: cada movimiento actualiza el stock en la misma transacción.
CREATE FUNCTION apply_inventory_movement() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  INSERT INTO stock_levels (business_id, establishment_id, variant_id, quantity, last_movement_at)
  VALUES (NEW.business_id, NEW.establishment_id, NEW.variant_id, NEW.quantity, NEW.occurred_at)
  ON CONFLICT (business_id, establishment_id, variant_id) DO UPDATE
    SET quantity = stock_levels.quantity + EXCLUDED.quantity,
        last_movement_at = GREATEST(stock_levels.last_movement_at, EXCLUDED.last_movement_at),
        updated_at = now();
  RETURN NEW;
END $$;
CREATE TRIGGER inventory_movements_project AFTER INSERT ON inventory_movements
  FOR EACH ROW EXECUTE FUNCTION apply_inventory_movement();

-- I. Clientes -------------------------------------------------------------------------------
CREATE TABLE customers (
  id           uuid PRIMARY KEY,
  business_id  uuid NOT NULL REFERENCES businesses (id) ON DELETE RESTRICT,
  doc_type     text NOT NULL DEFAULT 'NONE' CHECK (doc_type IN ('DNI', 'RUC', 'CE', 'PASAPORTE', 'NONE')),
  doc_number   text,
  name         text NOT NULL CHECK (length(btrim(name)) BETWEEN 1 AND 200),
  phone        text,
  email        text,
  address      text,
  credit_limit numeric(14,2) CHECK (credit_limit IS NULL OR credit_limit >= 0),
  version      integer NOT NULL DEFAULT 1,
  archived_at  timestamptz,
  created_at   timestamptz NOT NULL DEFAULT now(),
  updated_at   timestamptz NOT NULL DEFAULT now(),
  UNIQUE (business_id, id),
  CHECK (doc_type = 'NONE' OR doc_number IS NOT NULL),
  CHECK (doc_type <> 'DNI' OR doc_number ~ '^[0-9]{8}$'),
  CHECK (doc_type <> 'RUC' OR doc_number ~ '^[0-9]{11}$')
);
CREATE UNIQUE INDEX customers_doc_uq ON customers (business_id, doc_type, doc_number)
  WHERE doc_number IS NOT NULL AND archived_at IS NULL;

-- K. Caja -----------------------------------------------------------------------------------
CREATE TABLE cash_sessions (
  id               uuid PRIMARY KEY,
  business_id      uuid NOT NULL REFERENCES businesses (id) ON DELETE RESTRICT,
  establishment_id uuid NOT NULL,
  device_id        uuid NOT NULL,
  opened_by        uuid NOT NULL REFERENCES users (id) ON DELETE RESTRICT,
  opened_at        timestamptz NOT NULL,
  opening_amount   numeric(14,2) NOT NULL DEFAULT 0 CHECK (opening_amount >= 0),
  status           text NOT NULL DEFAULT 'open' CHECK (status IN ('open', 'closed')),
  closed_by        uuid REFERENCES users (id) ON DELETE RESTRICT,
  closed_at        timestamptz,
  expected_cash    numeric(14,2),
  counted_cash     numeric(14,2) CHECK (counted_cash IS NULL OR counted_cash >= 0),
  UNIQUE (business_id, id),
  FOREIGN KEY (business_id, establishment_id) REFERENCES establishments (business_id, id) ON DELETE RESTRICT,
  FOREIGN KEY (business_id, device_id) REFERENCES devices (business_id, id) ON DELETE RESTRICT,
  CHECK (status = 'open' OR (closed_at IS NOT NULL AND closed_by IS NOT NULL AND counted_cash IS NOT NULL))
);
CREATE UNIQUE INDEX cash_sessions_one_open ON cash_sessions (device_id) WHERE status = 'open';

-- G. Ventas ---------------------------------------------------------------------------------
-- Una venta completada es inmutable; solo puede pasar a 'voided' con motivo y autorización.

CREATE TABLE sales (
  id                 uuid PRIMARY KEY,
  business_id        uuid NOT NULL REFERENCES businesses (id) ON DELETE RESTRICT,
  establishment_id   uuid NOT NULL,
  device_id          uuid NOT NULL,
  cash_session_id    uuid,
  customer_id        uuid,
  local_number       text NOT NULL CHECK (local_number ~ '^D[0-9]{3}-[0-9]{6,}$'),
  mode               text NOT NULL CHECK (mode IN ('quick', 'guided', 'voice')),
  status             text NOT NULL CHECK (status IN ('completed', 'voided')),
  occurred_at        timestamptz NOT NULL,
  subtotal           numeric(14,2) NOT NULL CHECK (subtotal >= 0),   -- valor de venta (sin impuestos)
  tax_total          numeric(14,2) NOT NULL CHECK (tax_total >= 0),
  discount_total     numeric(14,2) NOT NULL DEFAULT 0 CHECK (discount_total >= 0), -- informativo
  total              numeric(14,2) NOT NULL CHECK (total >= 0),      -- precio de venta (con impuestos)
  notes              text,
  created_by         uuid NOT NULL REFERENCES users (id) ON DELETE RESTRICT,
  voided_at          timestamptz,
  voided_by          uuid REFERENCES users (id) ON DELETE RESTRICT,
  void_authorized_by uuid REFERENCES users (id) ON DELETE RESTRICT,
  void_reason        text,
  op_id              uuid NOT NULL,
  created_at         timestamptz NOT NULL DEFAULT now(),
  UNIQUE (business_id, id),
  UNIQUE (business_id, device_id, local_number),
  FOREIGN KEY (business_id, establishment_id) REFERENCES establishments (business_id, id) ON DELETE RESTRICT,
  FOREIGN KEY (business_id, device_id) REFERENCES devices (business_id, id) ON DELETE RESTRICT,
  FOREIGN KEY (business_id, cash_session_id) REFERENCES cash_sessions (business_id, id) ON DELETE RESTRICT,
  FOREIGN KEY (business_id, customer_id) REFERENCES customers (business_id, id) ON DELETE RESTRICT,
  CHECK (subtotal + tax_total = total),
  CHECK (status <> 'voided' OR (voided_at IS NOT NULL AND voided_by IS NOT NULL AND void_reason IS NOT NULL))
);
CREATE INDEX sales_business_time_idx ON sales (business_id, occurred_at DESC);
CREATE INDEX sales_customer_idx ON sales (business_id, customer_id) WHERE customer_id IS NOT NULL;

CREATE TABLE sale_items (
  id                   uuid PRIMARY KEY,
  business_id          uuid NOT NULL REFERENCES businesses (id) ON DELETE RESTRICT,
  sale_id              uuid NOT NULL,
  variant_id           uuid NOT NULL,
  line_no              smallint NOT NULL CHECK (line_no >= 1),
  description_snapshot text NOT NULL,
  quantity             numeric(14,3) NOT NULL CHECK (quantity > 0),
  unit_price           numeric(14,4) NOT NULL CHECK (unit_price >= 0),  -- con impuestos
  discount             numeric(14,2) NOT NULL DEFAULT 0 CHECK (discount >= 0),
  igv_affectation_code char(2) NOT NULL,
  tax_rate             numeric(5,4) NOT NULL CHECK (tax_rate >= 0 AND tax_rate < 1),
  line_subtotal        numeric(14,2) NOT NULL CHECK (line_subtotal >= 0),
  line_tax             numeric(14,2) NOT NULL CHECK (line_tax >= 0),
  line_total           numeric(14,2) NOT NULL CHECK (line_total >= 0),
  unit_cost_snapshot   numeric(14,4) NOT NULL DEFAULT 0 CHECK (unit_cost_snapshot >= 0),
  UNIQUE (business_id, id),
  UNIQUE (sale_id, line_no),
  FOREIGN KEY (business_id, sale_id) REFERENCES sales (business_id, id) ON DELETE RESTRICT,
  FOREIGN KEY (business_id, variant_id) REFERENCES product_variants (business_id, id) ON DELETE RESTRICT,
  CHECK (line_subtotal + line_tax = line_total),
  CHECK (line_total = round(quantity * unit_price, 2) - discount)
);
CREATE TRIGGER sale_items_immutable BEFORE UPDATE OR DELETE ON sale_items
  FOR EACH ROW EXECUTE FUNCTION forbid_mutation();

-- Totales de la cabecera = suma de líneas (verificado al COMMIT).
CREATE FUNCTION check_sale_totals() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE
  v_sale_id uuid;
  s record;
  agg record;
BEGIN
  -- PL/pgSQL resuelve los campos de NEW aunque la rama no se ejecute: usar IF, no CASE.
  IF TG_TABLE_NAME = 'sales' THEN
    v_sale_id := NEW.id;
  ELSE
    v_sale_id := NEW.sale_id;
  END IF;
  SELECT subtotal, tax_total, total INTO s FROM sales WHERE id = v_sale_id;
  SELECT coalesce(sum(line_subtotal), 0) AS st, coalesce(sum(line_tax), 0) AS tx,
         coalesce(sum(line_total), 0) AS tt, count(*) AS n
    INTO agg FROM sale_items WHERE sale_id = v_sale_id;
  IF agg.n = 0 THEN
    RAISE EXCEPTION 'venta % sin líneas', v_sale_id USING ERRCODE = 'MN002';
  END IF;
  IF s.subtotal <> agg.st OR s.tax_total <> agg.tx OR s.total <> agg.tt THEN
    RAISE EXCEPTION 'venta %: totales de cabecera (%/%/%) no cuadran con líneas (%/%/%)',
      v_sale_id, s.subtotal, s.tax_total, s.total, agg.st, agg.tx, agg.tt USING ERRCODE = 'MN003';
  END IF;
  RETURN NULL;
END $$;
CREATE CONSTRAINT TRIGGER sales_totals_check AFTER INSERT ON sales
  DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION check_sale_totals();
CREATE CONSTRAINT TRIGGER sale_items_totals_check AFTER INSERT ON sale_items
  DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION check_sale_totals();

-- Venta completada: solo se permite la transición completed -> voided.
CREATE FUNCTION guard_sale_update() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF TG_OP = 'DELETE' THEN
    RAISE EXCEPTION 'las ventas no se eliminan; anule con motivo' USING ERRCODE = 'MN001';
  END IF;
  IF OLD.status = 'voided' THEN
    RAISE EXCEPTION 'venta % ya anulada', OLD.id USING ERRCODE = 'MN001';
  END IF;
  IF NEW.status <> 'voided'
     OR (NEW.subtotal, NEW.tax_total, NEW.total, NEW.occurred_at, NEW.device_id,
         NEW.local_number, NEW.business_id, NEW.customer_id, NEW.created_by)
        IS DISTINCT FROM
        (OLD.subtotal, OLD.tax_total, OLD.total, OLD.occurred_at, OLD.device_id,
         OLD.local_number, OLD.business_id, OLD.customer_id, OLD.created_by) THEN
    RAISE EXCEPTION 'venta % es inmutable: solo se permite anular', OLD.id USING ERRCODE = 'MN001';
  END IF;
  RETURN NEW;
END $$;
CREATE TRIGGER sales_guard BEFORE UPDATE OR DELETE ON sales
  FOR EACH ROW EXECUTE FUNCTION guard_sale_update();

-- H. Cobros ---------------------------------------------------------------------------------
CREATE TABLE payments (
  id               uuid PRIMARY KEY,
  business_id      uuid NOT NULL REFERENCES businesses (id) ON DELETE RESTRICT,
  establishment_id uuid NOT NULL,
  sale_id          uuid,
  customer_id      uuid,
  cash_session_id  uuid,
  device_id        uuid,
  kind             text NOT NULL DEFAULT 'payment' CHECK (kind IN ('payment', 'refund')),
  method           text NOT NULL CHECK (method IN ('cash', 'yape', 'plin', 'card', 'transfer', 'other')),
  amount           numeric(14,2) NOT NULL CHECK (amount > 0),
  tendered         numeric(14,2) CHECK (tendered IS NULL OR tendered >= amount), -- efectivo entregado
  reference        text,          -- n.º de operación Yape/Plin/POS
  status           text NOT NULL DEFAULT 'confirmed' CHECK (status IN ('confirmed', 'voided')),
  received_at      timestamptz NOT NULL,
  recorded_by      uuid NOT NULL REFERENCES users (id) ON DELETE RESTRICT,
  reconciled_at    timestamptz,
  reconciled_by    uuid REFERENCES users (id) ON DELETE RESTRICT,
  void_reason      text,
  op_id            uuid NOT NULL,
  created_at       timestamptz NOT NULL DEFAULT now(),
  UNIQUE (business_id, id),
  FOREIGN KEY (business_id, establishment_id) REFERENCES establishments (business_id, id) ON DELETE RESTRICT,
  FOREIGN KEY (business_id, sale_id) REFERENCES sales (business_id, id) ON DELETE RESTRICT,
  FOREIGN KEY (business_id, customer_id) REFERENCES customers (business_id, id) ON DELETE RESTRICT,
  FOREIGN KEY (business_id, cash_session_id) REFERENCES cash_sessions (business_id, id) ON DELETE RESTRICT,
  FOREIGN KEY (business_id, device_id) REFERENCES devices (business_id, id) ON DELETE RESTRICT,
  CHECK (sale_id IS NOT NULL OR customer_id IS NOT NULL),
  CHECK (status <> 'voided' OR void_reason IS NOT NULL),
  CHECK (method <> 'cash' OR reference IS NULL OR length(reference) <= 64)
);
CREATE INDEX payments_sale_idx ON payments (sale_id) WHERE sale_id IS NOT NULL;
CREATE INDEX payments_customer_idx ON payments (business_id, customer_id) WHERE customer_id IS NOT NULL;

CREATE FUNCTION guard_payment_update() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF TG_OP = 'DELETE' THEN
    RAISE EXCEPTION 'los cobros no se eliminan; anule con motivo' USING ERRCODE = 'MN001';
  END IF;
  IF (NEW.amount, NEW.method, NEW.kind, NEW.sale_id, NEW.customer_id, NEW.business_id, NEW.received_at)
     IS DISTINCT FROM
     (OLD.amount, OLD.method, OLD.kind, OLD.sale_id, OLD.customer_id, OLD.business_id, OLD.received_at) THEN
    RAISE EXCEPTION 'cobro % es inmutable (solo anulación o conciliación)', OLD.id USING ERRCODE = 'MN001';
  END IF;
  IF OLD.status = 'voided' AND NEW.status <> 'voided' THEN
    RAISE EXCEPTION 'cobro % anulado no puede reactivarse', OLD.id USING ERRCODE = 'MN001';
  END IF;
  RETURN NEW;
END $$;
CREATE TRIGGER payments_guard BEFORE UPDATE OR DELETE ON payments
  FOR EACH ROW EXECUTE FUNCTION guard_payment_update();

-- M. Sincronización -------------------------------------------------------------------------
-- Bitácora de operaciones recibidas (inbox idempotente). op_id lo genera el dispositivo.
CREATE TABLE sync_events (
  op_id             uuid PRIMARY KEY,
  business_id       uuid NOT NULL REFERENCES businesses (id) ON DELETE RESTRICT,
  device_id         uuid NOT NULL,
  device_seq        bigint NOT NULL CHECK (device_seq >= 1),
  op_type           text NOT NULL CHECK (op_type ~ '^[a-z_]+\.[a-z_]+$'),  -- 'sale.complete'
  entity_type       text NOT NULL,
  entity_id         uuid NOT NULL,
  payload           jsonb NOT NULL,
  payload_hash      text NOT NULL,
  status            text NOT NULL CHECK (status IN ('applied', 'rejected', 'needs_review')),
  result            jsonb NOT NULL DEFAULT '{}'::jsonb,
  error_code        text,
  client_created_at timestamptz NOT NULL,
  client_clock_skew_ms integer,
  received_at       timestamptz NOT NULL DEFAULT now(),
  UNIQUE (device_id, device_seq),
  FOREIGN KEY (business_id, device_id) REFERENCES devices (business_id, id) ON DELETE RESTRICT,
  CHECK (status = 'applied' OR error_code IS NOT NULL)
);
CREATE INDEX sync_events_business_idx ON sync_events (business_id, received_at);
CREATE INDEX sync_events_attention_idx ON sync_events (business_id) WHERE status <> 'applied';

-- Fuente de cambios para pull incremental (cursor = seq).
CREATE TABLE sync_changes (
  seq          bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  business_id  uuid NOT NULL REFERENCES businesses (id) ON DELETE RESTRICT,
  entity_type  text NOT NULL,
  entity_id    uuid NOT NULL,
  change_type  text NOT NULL CHECK (change_type IN ('upsert', 'archive')),
  entity_version integer,
  origin_op_id uuid,
  origin_device_id uuid,
  changed_at   timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX sync_changes_cursor_idx ON sync_changes (business_id, seq);
CREATE TRIGGER sync_changes_append_only BEFORE UPDATE OR DELETE ON sync_changes
  FOR EACH ROW EXECUTE FUNCTION forbid_mutation();
"""

EXTRA_SQL = r"""
-- Resolución de conflictos de catálogo (SYNC_STRATEGY §5.4).
ALTER TABLE products ADD COLUMN changed_at timestamptz;          -- occurred_at del último cambio aplicado
ALTER TABLE product_variants ADD COLUMN price_changed_at timestamptz;
ALTER TABLE product_variants ADD COLUMN price_changed_rank smallint
  CHECK (price_changed_rank IS NULL OR price_changed_rank BETWEEN 1 AND 4);
-- Ventas por dispositivo y por cliente para el estado de cuenta.
CREATE INDEX ix_payments_sale_status ON payments (sale_id, status) WHERE sale_id IS NOT NULL;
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
    for table in reversed(TABLES):
        op.execute(f"DROP TABLE {table}")
    op.execute(
        """
        DROP FUNCTION guard_payment_update();
        DROP FUNCTION guard_sale_update();
        DROP FUNCTION check_sale_totals();
        DROP FUNCTION apply_inventory_movement();
        """
    )
