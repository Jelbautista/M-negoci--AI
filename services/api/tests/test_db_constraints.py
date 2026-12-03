"""Restricciones de la migración 0001, portadas de db/phase0/schema_checks.sql.

Cada prueba indica la aserción de Fase 0 de la que proviene, cuando corresponde.
"""

from collections.abc import Callable
from typing import Any
from uuid import UUID, uuid4

import psycopg
import pytest

pytestmark = pytest.mark.db

Conn = psycopg.Connection[Any]


def expect_sqlstate(conn: Conn, state: str, sql: str, params: tuple[Any, ...] = ()) -> None:
    with pytest.raises(psycopg.Error) as info, conn.transaction():
        conn.execute(sql, params)
    assert info.value.sqlstate == state, f"se esperaba {state}, se obtuvo {info.value.sqlstate}: {info.value}"


def new_user(conn: Conn, phone: str | None = None) -> UUID:
    phone = phone or f"+519{uuid4().int % 10**8:08d}"
    row = conn.execute(
        "INSERT INTO users (phone_e164, full_name) VALUES (%s, 'Persona de prueba') RETURNING id",
        (phone,),
    ).fetchone()
    assert row
    return UUID(str(row[0]))


def new_business(conn: Conn, owner: UUID, ruc: str | None = None) -> UUID:
    row = conn.execute(
        "INSERT INTO businesses (legal_name, business_type, ruc, created_by) "
        "VALUES ('Bodega', 'bodega', %s, %s) RETURNING id",
        (ruc, owner),
    ).fetchone()
    assert row
    return UUID(str(row[0]))


def new_establishment(conn: Conn, business: UUID, main: bool = False) -> UUID:
    row = conn.execute(
        "INSERT INTO establishments (business_id, name, is_main) VALUES (%s, 'Local', %s) RETURNING id",
        (business, main),
    ).fetchone()
    assert row
    return UUID(str(row[0]))


def role_id(conn: Conn, code: str) -> UUID:
    row = conn.execute("SELECT id FROM roles WHERE code = %s AND business_id IS NULL", (code,)).fetchone()
    assert row
    return UUID(str(row[0]))


def test_roles_del_sistema_sembrados(admin_conn: Conn) -> None:
    rows = admin_conn.execute("SELECT code FROM roles WHERE is_system ORDER BY code").fetchall()
    assert [r[0] for r in rows] == ["accountant", "admin", "cashier", "owner"]


def test_rol_del_sistema_no_se_duplica(admin_conn: Conn) -> None:
    expect_sqlstate(admin_conn, "23505", "INSERT INTO roles (code, name) VALUES ('owner', 'Otro')")


@pytest.mark.parametrize("phone", ["987654321", "+51 987654321", "+0123456789", "+51"])
def test_celular_debe_ser_e164(admin_conn: Conn, phone: str) -> None:
    expect_sqlstate(
        admin_conn, "23514", "INSERT INTO users (phone_e164, full_name) VALUES (%s, 'X')", (phone,)
    )


def test_celular_unico_entre_usuarios_activos(admin_conn: Conn) -> None:
    new_user(admin_conn, "+51900000001")
    expect_sqlstate(
        admin_conn,
        "23505",
        "INSERT INTO users (phone_e164, full_name) VALUES ('+51900000001', 'Y')",
    )


@pytest.mark.parametrize("ruc", ["12345678901", "2012345678", "20A23456789"])
def test_formato_de_ruc(admin_conn: Conn, ruc: str) -> None:
    owner = new_user(admin_conn)
    expect_sqlstate(
        admin_conn,
        "23514",
        "INSERT INTO businesses (legal_name, business_type, ruc, created_by) VALUES ('B','bodega',%s,%s)",
        (ruc, owner),
    )


def test_ruc_unico_entre_negocios_abiertos(admin_conn: Conn) -> None:
    owner = new_user(admin_conn)
    new_business(admin_conn, owner, "20123456789")
    expect_sqlstate(
        admin_conn,
        "23505",
        "INSERT INTO businesses (legal_name, business_type, ruc, created_by) "
        "VALUES ('B2','bodega','20123456789',%s)",
        (owner,),
    )


def test_un_solo_local_principal(admin_conn: Conn) -> None:
    owner = new_user(admin_conn)
    biz = new_business(admin_conn, owner)
    new_establishment(admin_conn, biz, main=True)
    expect_sqlstate(
        admin_conn,
        "23505",
        "INSERT INTO establishments (business_id, name, is_main) VALUES (%s, 'Otro', true)",
        (biz,),
    )


def test_membresia_no_referencia_local_de_otro_negocio(admin_conn: Conn) -> None:
    """Equivalente a T01: FK compuesta impide referencias entre negocios."""
    owner = new_user(admin_conn)
    biz_a, biz_b = new_business(admin_conn, owner), new_business(admin_conn, owner)
    est_b = new_establishment(admin_conn, biz_b)
    expect_sqlstate(
        admin_conn,
        "23503",
        "INSERT INTO memberships (business_id, user_id, role_id, establishment_id) VALUES (%s,%s,%s,%s)",
        (biz_a, owner, role_id(admin_conn, "cashier"), est_b),
    )


def test_una_membresia_por_usuario_y_negocio(admin_conn: Conn) -> None:
    owner = new_user(admin_conn)
    biz = new_business(admin_conn, owner)
    sql = "INSERT INTO memberships (business_id, user_id, role_id) VALUES (%s,%s,%s)"
    admin_conn.execute(sql, (biz, owner, role_id(admin_conn, "owner")))
    expect_sqlstate(admin_conn, "23505", sql, (biz, owner, role_id(admin_conn, "cashier")))


def test_dispositivos_codigo_unico_y_revocacion_coherente(admin_conn: Conn) -> None:
    owner = new_user(admin_conn)
    biz = new_business(admin_conn, owner)
    sql = (
        "INSERT INTO devices (id, business_id, registered_by, device_code, name, status, revoked_at) "
        "VALUES (%s,%s,%s,%s,'Celular',%s,%s)"
    )
    admin_conn.execute(sql, (uuid4(), biz, owner, 1, "active", None))
    expect_sqlstate(admin_conn, "23505", sql, (uuid4(), biz, owner, 1, "active", None))
    expect_sqlstate(admin_conn, "23514", sql, (uuid4(), biz, owner, 1000, "active", None))
    expect_sqlstate(admin_conn, "23514", sql, (uuid4(), biz, owner, 2, "revoked", None))


def test_auditoria_append_only(admin_conn: Conn) -> None:
    """Equivalente a T35."""
    admin_conn.execute("INSERT INTO audit_logs (actor_type, action) VALUES ('system', 'test.event')")
    expect_sqlstate(admin_conn, "MN001", "UPDATE audit_logs SET reason = 'cambio'")
    expect_sqlstate(admin_conn, "MN001", "DELETE FROM audit_logs")


def test_updated_at_se_actualiza(admin_conn: Conn) -> None:
    owner = new_user(admin_conn)
    before = admin_conn.execute("SELECT updated_at FROM users WHERE id = %s", (owner,)).fetchone()
    admin_conn.execute("SELECT pg_sleep(0.01)")
    # now() es fijo dentro de la transacción: se confirma para observar el cambio
    admin_conn.commit()
    admin_conn.execute("UPDATE users SET full_name = 'Nuevo' WHERE id = %s", (owner,))
    after = admin_conn.execute("SELECT updated_at FROM users WHERE id = %s", (owner,)).fetchone()
    assert before is not None
    assert after is not None
    assert after[0] > before[0]


Setter = Callable[[str], None]


@pytest.fixture
def two_businesses(test_db: Any) -> dict[str, UUID]:
    """Datos confirmados para probar RLS desde otra conexión (rol de aplicación)."""
    with psycopg.connect(test_db.admin_dsn) as conn:
        owner = new_user(conn)
        a, b = new_business(conn, owner), new_business(conn, owner)
        ids = {
            "a": a,
            "b": b,
            "est_a": new_establishment(conn, a),
            "est_b": new_establishment(conn, b),
        }
        conn.commit()
    return ids


def test_rls_aislamiento_con_rol_de_aplicacion(test_db: Any, two_businesses: dict[str, UUID]) -> None:
    """Equivalente a T36–T40, con el rol real sin privilegios."""
    with psycopg.connect(test_db.app_dsn) as conn:
        assert conn.execute("SELECT count(*) FROM establishments").fetchone() == (0,), "sin contexto"
        conn.execute("SELECT set_config('app.business_id', %s, true)", (str(two_businesses["a"]),))
        visible = {UUID(str(r[0])) for r in conn.execute("SELECT id FROM establishments").fetchall()}
        assert two_businesses["est_a"] in visible
        assert two_businesses["est_b"] not in visible
        expect_sqlstate(
            conn,
            "42501",
            "INSERT INTO establishments (business_id, name) VALUES (%s, 'Intruso')",
            (two_businesses["b"],),
        )
        conn.rollback()
        # El contexto era local a la transacción: no se filtra a la siguiente.
        assert conn.execute("SELECT count(*) FROM establishments").fetchone() == (0,)


def test_rol_de_aplicacion_no_puede_borrar(test_db: Any, two_businesses: dict[str, UUID]) -> None:
    with psycopg.connect(test_db.app_dsn) as conn:
        conn.execute("SELECT set_config('app.business_id', %s, true)", (str(two_businesses["a"]),))
        expect_sqlstate(conn, "42501", "DELETE FROM establishments")
        expect_sqlstate(conn, "42501", "UPDATE audit_logs SET reason = 'x'")


def test_rol_de_aplicacion_no_es_superusuario_ni_salta_rls(test_db: Any) -> None:
    with psycopg.connect(test_db.app_dsn) as conn:
        row = conn.execute(
            "SELECT rolsuper, rolbypassrls FROM pg_roles WHERE rolname = current_user"
        ).fetchone()
    assert row == (False, False)
