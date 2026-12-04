"""Restricciones de la migración 0003, portadas de db/phase0/schema_checks.sql (T03–T25)."""

from dataclasses import dataclass
from typing import Any
from uuid import UUID, uuid4

import psycopg
import pytest

from tests.test_db_constraints import expect_sqlstate, new_business, new_establishment, new_user

pytestmark = pytest.mark.db

Conn = psycopg.Connection[Any]


@dataclass(frozen=True)
class Shop:
    user: UUID
    business: UUID
    establishment: UUID
    device: UUID
    variant: UUID


def make_shop(conn: Conn, device_code: int = 1) -> Shop:
    user = new_user(conn)
    business = new_business(conn, user)
    est = new_establishment(conn, business, main=True)
    device, product, variant = uuid4(), uuid4(), uuid4()
    conn.execute(
        "INSERT INTO devices (id, business_id, registered_by, device_code, name) VALUES (%s,%s,%s,%s,'C')",
        (device, business, user, device_code),
    )
    conn.execute(
        "INSERT INTO products (id, business_id, name) VALUES (%s,%s,'Gaseosa 500 ml')", (product, business)
    )
    conn.execute(
        "INSERT INTO product_variants (id, business_id, product_id, sale_price, avg_cost, is_default) "
        "VALUES (%s,%s,%s,2.5,1.8,true)",
        (variant, business, product),
    )
    return Shop(user, business, est, device, variant)


SALE_SQL = (
    "INSERT INTO sales (id, business_id, establishment_id, device_id, local_number, mode, status, occurred_at,"
    " subtotal, tax_total, total, created_by, op_id) VALUES (%s,%s,%s,%s,%s,'quick','completed',now(),%s,%s,%s,%s,%s)"
)
ITEM_SQL = (
    "INSERT INTO sale_items (id, business_id, sale_id, variant_id, line_no, description_snapshot, quantity,"
    " unit_price, igv_affectation_code, tax_rate, line_subtotal, line_tax, line_total, unit_cost_snapshot)"
    " VALUES (%s,%s,%s,%s,1,'Gaseosa',%s,2.5,'10',0.18,%s,%s,%s,1.8)"
)


def insert_sale(
    conn: Conn,
    s: Shop,
    number: str = "D001-000001",
    head: tuple[str, str, str] = ("8.47", "1.53", "10.00"),
    line: tuple[str, str, str, str] = ("4", "8.47", "1.53", "10.00"),
) -> tuple[UUID, UUID]:
    sale, item = uuid4(), uuid4()
    conn.execute(SALE_SQL, (sale, s.business, s.establishment, s.device, number, *head, s.user, uuid4()))
    conn.execute(ITEM_SQL, (item, s.business, sale, s.variant, *line))
    return sale, item


def deferred(conn: Conn) -> None:
    conn.execute("SET CONSTRAINTS ALL IMMEDIATE")


def test_venta_valida_y_stock_negativo_visible(admin_conn: Conn) -> None:
    """T03–T04."""
    s = make_shop(admin_conn)
    _, item = insert_sale(admin_conn, s)
    admin_conn.execute(
        "INSERT INTO inventory_movements (id, business_id, establishment_id, variant_id, movement_type, quantity,"
        " source_type, source_id, occurred_at, created_by) VALUES (%s,%s,%s,%s,'sale',-4,'sale_item',%s,now(),%s)",
        (uuid4(), s.business, s.establishment, s.variant, item, s.user),
    )
    deferred(admin_conn)
    row = admin_conn.execute(
        "SELECT quantity FROM stock_levels WHERE variant_id = %s", (s.variant,)
    ).fetchone()
    assert row is not None
    assert row[0] == -4


def test_cabecera_que_no_cuadra(admin_conn: Conn) -> None:
    """T05."""
    s = make_shop(admin_conn)
    with pytest.raises(psycopg.Error) as info, admin_conn.transaction():
        insert_sale(admin_conn, s, head=("16.95", "3.05", "20.00"))
        deferred(admin_conn)
    assert info.value.sqlstate == "MN003"


def test_venta_sin_lineas(admin_conn: Conn) -> None:
    """T06."""
    s = make_shop(admin_conn)
    with pytest.raises(psycopg.Error) as info, admin_conn.transaction():
        admin_conn.execute(
            SALE_SQL,
            (uuid4(), s.business, s.establishment, s.device, "D001-000009", 0, 0, 0, s.user, uuid4()),
        )
        deferred(admin_conn)
    assert info.value.sqlstate == "MN002"


def test_linea_con_formula_incorrecta(admin_conn: Conn) -> None:
    """T07: line_total = round(cantidad x precio, 2) - descuento."""
    s = make_shop(admin_conn)
    with pytest.raises(psycopg.Error) as info, admin_conn.transaction():
        insert_sale(admin_conn, s, line=("3", "8.47", "1.53", "10.00"))
    assert info.value.sqlstate == "23514"


def test_kardex_idempotente_y_append_only(admin_conn: Conn) -> None:
    """T08–T10."""
    s = make_shop(admin_conn)
    _, item = insert_sale(admin_conn, s)
    mov_sql = (
        "INSERT INTO inventory_movements (id, business_id, establishment_id, variant_id, movement_type, quantity,"
        " source_type, source_id, reason, occurred_at, created_by)"
        " VALUES (%s,%s,%s,%s,%s,%s,%s,%s,%s,now(),%s)"
    )
    mov = uuid4()
    admin_conn.execute(
        mov_sql, (mov, s.business, s.establishment, s.variant, "sale", -4, "sale_item", item, None, s.user)
    )
    expect_sqlstate(
        admin_conn,
        "23505",
        mov_sql,
        (uuid4(), s.business, s.establishment, s.variant, "sale", -4, "sale_item", item, None, s.user),
    )
    expect_sqlstate(admin_conn, "MN001", "DELETE FROM inventory_movements WHERE id = %s", (mov,))
    expect_sqlstate(
        admin_conn,
        "23514",
        mov_sql,
        (uuid4(), s.business, s.establishment, s.variant, "adjustment", -1, None, None, None, s.user),
    )


def test_venta_inmutable_y_anulacion_compensatoria(admin_conn: Conn) -> None:
    """T11–T20."""
    s = make_shop(admin_conn)
    sale, item = insert_sale(admin_conn, s)
    deferred(admin_conn)
    expect_sqlstate(
        admin_conn,
        "MN001",
        "UPDATE sales SET total = 5, subtotal = 4.24, tax_total = 0.76 WHERE id = %s",
        (sale,),
    )
    expect_sqlstate(admin_conn, "23514", "UPDATE sales SET status = 'voided' WHERE id = %s", (sale,))
    expect_sqlstate(admin_conn, "MN001", "UPDATE sale_items SET quantity = 1 WHERE id = %s", (item,))
    expect_sqlstate(admin_conn, "MN001", "DELETE FROM sales WHERE id = %s", (sale,))
    payment = uuid4()
    admin_conn.execute(
        "INSERT INTO payments (id, business_id, establishment_id, sale_id, method, amount, tendered, received_at,"
        " recorded_by, op_id) VALUES (%s,%s,%s,%s,'cash',10,20,now(),%s,%s)",
        (payment, s.business, s.establishment, sale, s.user, uuid4()),
    )
    expect_sqlstate(admin_conn, "MN001", "UPDATE payments SET amount = 9 WHERE id = %s", (payment,))
    admin_conn.execute(
        "UPDATE payments SET status='voided', void_reason='venta anulada' WHERE id = %s", (payment,)
    )
    admin_conn.execute(
        "UPDATE sales SET status='voided', voided_at=now(), voided_by=%s, void_reason='devolución' WHERE id=%s",
        (s.user, sale),
    )
    expect_sqlstate(admin_conn, "MN001", "UPDATE sales SET notes = 'x' WHERE id = %s", (sale,))


def test_idempotencia_de_sincronizacion_y_numeracion(admin_conn: Conn) -> None:
    """T21–T25."""
    s = make_shop(admin_conn)
    sql = (
        "INSERT INTO sync_events (op_id, business_id, device_id, device_seq, op_type, entity_type, entity_id,"
        " payload, payload_hash, status, client_created_at) VALUES (%s,%s,%s,%s,'sale.complete','sale',%s,'{}','h','applied',now())"
    )
    op = uuid4()
    admin_conn.execute(sql, (op, s.business, s.device, 1, uuid4()))
    expect_sqlstate(admin_conn, "23505", sql, (op, s.business, s.device, 2, uuid4()))
    expect_sqlstate(admin_conn, "23505", sql, (uuid4(), s.business, s.device, 1, uuid4()))
    insert_sale(admin_conn, s, number="D001-000001")
    with pytest.raises(psycopg.Error) as info, admin_conn.transaction():
        insert_sale(admin_conn, s, number="D001-000001")
    assert info.value.sqlstate == "23505"


def test_rls_en_tablas_de_ventas_con_rol_de_aplicacion(test_db: Any) -> None:
    with psycopg.connect(test_db.admin_dsn) as conn:
        a = make_shop(conn)
        b = make_shop(conn)
        insert_sale(conn, a)
        insert_sale(conn, b)
        conn.commit()
    with psycopg.connect(test_db.app_dsn) as conn:
        for table in ("sales", "sale_items", "products", "product_variants", "stock_levels", "sync_events"):
            assert conn.execute(f"SELECT count(*) FROM {table}").fetchone() == (0,), table
        conn.execute("SELECT set_config('app.business_id', %s, true)", (str(a.business),))
        businesses = {r[0] for r in conn.execute("SELECT business_id FROM sales").fetchall()}
        assert businesses == {a.business}
        expect_sqlstate(conn, "42501", "DELETE FROM sales")
        expect_sqlstate(conn, "42501", "DELETE FROM payments")
