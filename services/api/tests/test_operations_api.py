"""Operaciones del incremento 2.3: compras, conteo, fiado, anulaciones, caja y gastos."""

from datetime import timedelta
from decimal import Decimal
from typing import Any
from uuid import UUID

import psycopg
import pytest

from app.core.ids import uuid7
from tests.conftest import ApiClient
from tests.test_sync_api import T0, Device, member_device, owner_device

pytestmark = [pytest.mark.db, pytest.mark.anyio]


async def product_with_stock(d: Device, stock: str | None = None, price: str = "2.5000") -> UUID:
    op, _, variant = d.product_op(stock=stock, price=price)
    [res] = await d.push([op])
    assert res["status"] == "applied", res
    return variant


def purchase_op(
    d: Device, items: list[dict[str, Any]], total: str, **extra: Any
) -> tuple[dict[str, Any], UUID]:
    pid = uuid7()
    payload = {
        "id": str(pid),
        "purchase_date": "2026-12-15",
        "items": items,
        "total": total,
        "payment_status": "paid",
        "payment_method": "cash",
        **extra,
    }
    return d.op("purchase.receive", "purchase", pid, payload, extra.pop("at", T0)), pid


def item(
    variant: UUID, qty: str, *, unit_cost: str | None = None, line_total: str | None = None
) -> dict[str, Any]:
    out: dict[str, Any] = {"id": str(uuid7()), "variant_id": str(variant), "quantity": qty}
    if unit_cost:
        out["unit_cost"] = unit_cost
    if line_total:
        out["line_total"] = line_total
    return out


async def avg_cost(d: Device, variant: UUID) -> str:
    pull = await d.pull()
    prods = [c["data"] for c in pull["changes"] if c["entity_type"] == "product"]
    for prod in reversed(prods):
        for v in prod["variants"]:
            if v["id"] == str(variant):
                return str(v["avg_cost"])
    raise AssertionError("variante no encontrada en el pull")


def stock_of(conn: psycopg.Connection[Any], variant: UUID) -> Decimal:
    row = conn.execute("SELECT quantity FROM stock_levels WHERE variant_id = %s", (variant,)).fetchone()
    assert row is not None
    return Decimal(row[0])


# --------------------------------------------------------------------------------------- compras


async def test_compra_actualiza_stock_y_costo_promedio_us_e_01(api: ApiClient, test_db: Any) -> None:
    d = await owner_device(api)
    variant = await product_with_stock(d)
    op1, _ = purchase_op(d, [item(variant, "3", unit_cost="18.0000")], "54.00")
    op2, _ = purchase_op(d, [item(variant, "10", line_total="190.00")], "190.00")
    r1, r2 = await d.push([op1, op2])
    assert r1["result"]["avg_costs"][str(variant)] == "18.0000"
    assert r2["result"]["avg_costs"][str(variant)] == "18.7692", "ejemplo de US-E-01"
    assert await avg_cost(d, variant) == "18.7692"
    with psycopg.connect(test_db.admin_dsn) as conn:
        assert stock_of(conn, variant) == Decimal("13")


async def test_compra_invalida(api: ApiClient) -> None:
    d = await owner_device(api)
    variant = await product_with_stock(d)
    bad_total, _ = purchase_op(d, [item(variant, "2", unit_cost="1.5000")], "4.00")
    no_method, _ = purchase_op(d, [item(variant, "1", unit_cost="1.0000")], "1.00", payment_method=None)
    both, _ = purchase_op(d, [item(variant, "1", unit_cost="1.0000", line_total="1.00")], "1.00")
    unknown_supplier, _ = purchase_op(
        d, [item(variant, "1", unit_cost="1.0000")], "1.00", supplier_id=str(uuid7())
    )
    r = await d.push([bad_total, no_method, both, unknown_supplier])
    assert [x["error"]["code"] for x in r] == [
        "purchase.totals_mismatch",
        "validation.invalid",
        "validation.invalid",
        "supplier.unknown",
    ]


async def test_compra_con_proveedor_a_credito_y_anulacion(api: ApiClient, test_db: Any) -> None:
    d = await owner_device(api)
    variant = await product_with_stock(d, stock="5.000")
    sid = uuid7()
    sup = d.op(
        "supplier.upsert",
        "supplier",
        sid,
        {"id": str(sid), "name": "Distribuidora Lima", "doc_type": "RUC", "doc_number": "20123456789"},
    )
    buy, pid = purchase_op(
        d,
        [item(variant, "6", unit_cost="2.0000")],
        "12.00",
        supplier_id=str(sid),
        payment_status="pending",
        payment_method=None,
    )
    rs = await d.push([sup, buy])
    assert [x["status"] for x in rs] == ["applied", "applied"]
    void = d.op("purchase.void", "purchase", pid, {"id": str(pid), "reason": "mercadería devuelta"})
    [rv] = await d.push([void])
    assert rv["result"]["voided"] is True
    again = d.op("purchase.void", "purchase", pid, {"id": str(pid), "reason": "otra vez"})
    [ra] = await d.push([again])
    assert ra["result"]["already_voided"] is True
    with psycopg.connect(test_db.admin_dsn) as conn:
        assert stock_of(conn, variant) == Decimal("5"), "la anulación devuelve exactamente lo recibido"


# ---------------------------------------------------------------------------------------- conteo


async def test_conteo_concurrente_con_ventas_e6(api: ApiClient, test_db: Any) -> None:
    """US-F-04 / SYNC_STRATEGY §5.3: stock 14 a las 10:00, venta de 2 a las 10:07 en otro celular,
    conteo de 12 hecho a las 10:05 -> ajuste −2, stock final 10, marcado para revisión."""
    owner = await owner_device(api)
    cashier = await member_device(api, owner, "cashier")
    variant = await product_with_stock(owner, stock="14.000")
    sale, _ = cashier.sale_op([(variant, "2.000", "2.5000")], at=T0 + timedelta(minutes=7))
    await cashier.push([sale])
    cid = uuid7()
    count = owner.op(
        "inventory.count",
        "inventory_movement",
        cid,
        {
            "id": str(cid),
            "variant_id": str(variant),
            "counted": "12.000",
            "counted_at": (T0 + timedelta(minutes=5)).isoformat(),
        },
        T0 + timedelta(minutes=20),
    )
    [res] = await owner.push([count])
    assert res["result"]["system_quantity"] == "14.000"
    assert res["result"]["delta"] == "-2.000"
    assert "inventory.count_needs_review" in res["result"]["warnings"]
    with psycopg.connect(test_db.admin_dsn) as conn:
        assert stock_of(conn, variant) == Decimal("10")


async def test_conteo_que_coincide_no_genera_movimiento(api: ApiClient, test_db: Any) -> None:
    d = await owner_device(api)
    variant = await product_with_stock(d, stock="7.000")
    cid = uuid7()
    count = d.op(
        "inventory.count",
        "inventory_movement",
        cid,
        {
            "id": str(cid),
            "variant_id": str(variant),
            "counted": "7",
            "counted_at": (T0 + timedelta(hours=1)).isoformat(),
        },
    )
    [res] = await d.push([count])
    assert res["result"]["delta"] == "0.000"
    assert "warnings" not in res["result"]
    with psycopg.connect(test_db.admin_dsn) as conn:
        n = conn.execute(
            "SELECT count(*) FROM inventory_movements WHERE variant_id=%s AND movement_type='count'",
            (variant,),
        ).fetchone()
    assert n == (0,)


# ----------------------------------------------------------------------------------------- fiado


def customer_op(d: Device, name: str = "Don Pedro", **extra: Any) -> tuple[dict[str, Any], UUID]:
    cid = uuid7()
    return d.op("customer.upsert", "customer", cid, {"id": str(cid), "name": name, **extra}), cid


async def balance(d: Device, customer: UUID) -> str:
    pull = await d.pull()
    rows = [
        c["data"]
        for c in pull["changes"]
        if c["entity_type"] == "customer" and c["entity_id"] == str(customer)
    ]
    return str(rows[-1]["balance"])


async def test_fiado_abonos_y_saldo_us_i_02(api: ApiClient) -> None:
    d = await owner_device(api)
    variant = await product_with_stock(d, price="5.0000")
    cop, customer = customer_op(d, phone="987654321")
    sale, _ = d.sale_op([(variant, "9.000", "5.0000")], pay="0.00", customer_id=customer)
    sale["payload"]["payments"] = []  # todo al fiado
    r = await d.push([cop, sale])
    assert r[1]["result"]["balance_due"] == "45.00"
    assert await balance(d, customer) == "45.00"

    def abono(amount: str) -> tuple[dict[str, Any], UUID]:
        pid = uuid7()
        return d.op(
            "payment.record",
            "payment",
            pid,
            {"id": str(pid), "customer_id": str(customer), "method": "yape", "amount": amount},
        ), pid

    a1, a1_id = abono("20.00")
    [ra] = await d.push([a1])
    assert ra["result"]["balance"] == "25.00"
    too_much, _ = abono("30.00")
    [rx] = await d.push([too_much])
    assert rx["error"]["code"] == "payment.exceeds_balance"
    void = d.op("payment.void", "payment", a1_id, {"id": str(a1_id), "reason": "Yape no llegó"})
    [rv] = await d.push([void])
    assert rv["result"]["voided"] is True
    assert await balance(d, customer) == "45.00"


async def test_cliente_con_documento_repetido(api: ApiClient) -> None:
    d = await owner_device(api)
    first, _first_id = customer_op(d, doc_type="DNI", doc_number="12345678")
    second, _ = customer_op(d, name="Pedro", doc_type="DNI", doc_number="12345678")
    bad_dni, _ = customer_op(d, doc_type="DNI", doc_number="123")
    r = await d.push([first, second, bad_dni])
    assert r[0]["status"] == "applied"
    assert r[1]["error"]["code"] == "customer.duplicate_doc"
    assert r[2]["error"]["code"] == "validation.invalid"


# ------------------------------------------------------------------------------------ anulaciones


async def set_pin(owner: Device, pin: str) -> None:
    r = await owner.phone.client.put("/v1/membership/pin", json={"pin": pin}, headers=owner.phone.auth)
    assert r.status_code == 204


async def test_duenio_anula_venta_y_se_compensa(api: ApiClient, test_db: Any) -> None:
    d = await owner_device(api)
    variant = await product_with_stock(d, stock="10.000")
    sale, sale_id = d.sale_op([(variant, "4.000", "2.5000")])
    await d.push([sale])
    void = d.op("sale.void", "sale", sale_id, {"id": str(sale_id), "reason": "cliente devolvió"})
    [r] = await d.push([void])
    assert r["result"] == {"sale_id": str(sale_id), "voided": True, "refund_due": "10.00"}
    again = d.op("sale.void", "sale", sale_id, {"id": str(sale_id), "reason": "repetido"})
    [r2] = await d.push([again])
    assert r2["result"]["already_voided"] is True
    with psycopg.connect(test_db.admin_dsn) as conn:
        assert stock_of(conn, variant) == Decimal("10")
        status = conn.execute("SELECT status FROM payments WHERE sale_id=%s", (sale_id,)).fetchone()
        audit = conn.execute(
            "SELECT count(*) FROM audit_logs WHERE action='sale.void' AND entity_id=%s", (sale_id,)
        ).fetchone()
    assert status == ("voided",)
    assert audit == (1,)


async def test_vendedora_anula_solo_con_pin_del_duenio_us_g_04(api: ApiClient, test_db: Any) -> None:
    owner = await owner_device(api)
    cashier = await member_device(api, owner, "cashier")
    await set_pin(owner, "2580")
    owner_id = (await owner.phone.client.get("/v1/me", headers=owner.phone.auth)).json()["user"]["id"]
    variant = await product_with_stock(owner, stock="5.000")
    sale, sale_id = cashier.sale_op([(variant, "1.000", "2.5000")])
    await cashier.push([sale])

    def void(auth: dict[str, str] | None) -> dict[str, Any]:
        payload: dict[str, Any] = {"id": str(sale_id), "reason": "me equivoqué de producto"}
        if auth:
            payload["authorization"] = auth
        return cashier.op("sale.void", "sale", sale_id, payload)

    [r1] = await cashier.push([void(None)])
    assert r1["error"]["code"] == "sale.void_requires_authorization"
    [r2] = await cashier.push([void({"user_id": owner_id, "pin": "1357"})])
    assert r2["error"]["code"] == "sale.void_pin_invalid"
    [r3] = await cashier.push([void({"user_id": owner_id, "pin": "2580"})])
    assert r3["result"]["voided"] is True
    with psycopg.connect(test_db.admin_dsn) as conn:
        row = conn.execute(
            "SELECT void_authorized_by, voided_by FROM sales WHERE id=%s", (sale_id,)
        ).fetchone()
        pins = [
            p[0]
            for p in conn.execute(
                "SELECT payload->'authorization'->>'pin' FROM sync_events WHERE op_type='sale.void'"
                " AND entity_id=%s",
                (sale_id,),
            )
        ]
    assert row is not None
    assert str(row[0]) == owner_id
    assert str(row[1]) != owner_id, "anuló la vendedora, autorizó la dueña"
    assert pins.count("***") == 2, "los dos intentos con PIN quedan enmascarados"
    assert not {"2580", "1357"} & set(pins), "el PIN nunca se guarda en la bitácora de sincronización"


# ----------------------------------------------------------------------------------- caja y gastos


async def test_caja_esperado_contado_y_diferencia(api: ApiClient) -> None:
    d = await owner_device(api)
    variant = await product_with_stock(d, price="10.0000")
    cash_id = uuid7()
    opened = d.op("cash.open", "cash_session", cash_id, {"id": str(cash_id), "opening_amount": "50.00"})
    cash_sale, _ = d.sale_op([(variant, "1.000", "10.0000")])
    yape_sale, _ = d.sale_op([(variant, "1.000", "10.0000")], pay=None)
    yape_sale["payload"]["payments"] = [{"id": str(uuid7()), "method": "yape", "amount": "10.00"}]
    eid = uuid7()
    expense = d.op(
        "expense.record",
        "expense",
        eid,
        {
            "id": str(eid),
            "category": "supplies",
            "description": "bolsas",
            "amount": "3.00",
            "payment_method": "cash",
        },
    )
    buy, _ = purchase_op(d, [item(variant, "1", unit_cost="7.0000")], "7.00")
    results = await d.push([opened, cash_sale, yape_sale, expense, buy])
    assert {r["status"] for r in results} == {"applied"}, results
    reopen = d.op(
        "cash.open", "cash_session", (other := uuid7()), {"id": str(other), "opening_amount": "0.00"}
    )
    [ro] = await d.push([reopen])
    assert ro["error"]["code"] == "cash.already_open"
    close = d.op(
        "cash.close",
        "cash_session",
        cash_id,
        {"id": str(cash_id), "counted_cash": "48.00"},
        T0 + timedelta(hours=8),
    )
    [rc] = await d.push([close])
    # 50 fondo + 10 venta en efectivo − 3 gasto − 7 compra en efectivo (Yape no entra a la caja)
    assert rc["result"]["expected"] == "50.00"
    assert rc["result"]["difference"] == "-2.00"


async def test_caja_solo_se_cierra_desde_su_celular_y_admin_opera_caja(api: ApiClient) -> None:
    owner = await owner_device(api)
    admin = await member_device(api, owner, "admin")
    cash_id = uuid7()
    [r] = await admin.push([admin.op("cash.open", "cash_session", cash_id, {"id": str(cash_id)})])
    assert r["status"] == "applied", "el administrador también opera la caja"
    [rc] = await owner.push(
        [owner.op("cash.close", "cash_session", cash_id, {"id": str(cash_id), "counted_cash": "0.00"})]
    )
    assert rc["error"]["code"] == "cash.other_device"


async def test_gastos_permisos_y_anulacion(api: ApiClient) -> None:
    owner = await owner_device(api)
    cashier = await member_device(api, owner, "cashier")
    eid = uuid7()
    payload = {"id": str(eid), "category": "utilities", "amount": "80.00", "payment_method": "transfer"}
    [rf] = await cashier.push([cashier.op("expense.record", "expense", eid, payload)])
    assert rf["error"]["code"] == "authz.forbidden"
    [ro] = await owner.push([owner.op("expense.record", "expense", eid, payload)])
    assert ro["status"] == "applied"
    [rv] = await owner.push(
        [owner.op("expense.void", "expense", eid, {"id": str(eid), "reason": "duplicado"})]
    )
    assert rv["result"]["voided"] is True
    bad = uuid7()
    [rb] = await owner.push(
        [
            owner.op(
                "expense.record",
                "expense",
                bad,
                {"id": str(bad), "category": "fiesta", "amount": "1.00", "payment_method": "cash"},
            )
        ]
    )
    assert rb["error"]["code"] == "validation.invalid"


async def test_costo_promedio_ignora_stock_negativo(api: ApiClient) -> None:
    """Vendido sin stock (−2) y luego comprado a 3.00: el costo es 3.00, no un promedio distorsionado."""
    d = await owner_device(api)
    variant = await product_with_stock(d)
    sale, _ = d.sale_op([(variant, "2.000", "2.5000")])
    buy, _ = purchase_op(d, [item(variant, "5", unit_cost="3.0000")], "15.00")
    [_, rb] = await d.push([sale, buy])
    assert rb["result"]["avg_costs"][str(variant)] == "3.0000"


async def test_pin_sin_usuario_y_bloqueo_por_intentos(api: ApiClient) -> None:
    """La vendedora solo escribe el PIN (sin elegir quién autoriza); 5 PIN incorrectos bloquean."""
    owner = await owner_device(api)
    cashier = await member_device(api, owner, "cashier")
    await set_pin(owner, "2580")
    variant = await product_with_stock(owner, stock="9.000")
    sale, sale_id = cashier.sale_op([(variant, "1.000", "2.5000")])
    await cashier.push([sale])

    def void(pin: str) -> dict[str, Any]:
        return cashier.op(
            "sale.void",
            "sale",
            sale_id,
            {"id": str(sale_id), "reason": "error de cobro", "authorization": {"pin": pin}},
        )

    for _ in range(5):
        [r] = await cashier.push([void("1357")])
        assert r["error"]["code"] == "sale.void_pin_invalid"
    [locked] = await cashier.push([void("2580")])
    assert locked["error"]["code"] == "sale.void_pin_locked", "ni el PIN correcto pasa durante el bloqueo"
    [owner_void] = await owner.push(
        [owner.op("sale.void", "sale", sale_id, {"id": str(sale_id), "reason": "cliente se arrepintió"})]
    )
    assert owner_void["result"] is not None, owner_void
    assert owner_void["result"]["voided"] is True, "la dueña sí puede anular directamente"


async def test_pin_sin_usuario_correcto_autoriza(api: ApiClient) -> None:
    owner = await owner_device(api)
    cashier = await member_device(api, owner, "cashier")
    await set_pin(owner, "2580")
    variant = await product_with_stock(owner, stock="9.000")
    sale, sale_id = cashier.sale_op([(variant, "1.000", "2.5000")])
    await cashier.push([sale])
    [r] = await cashier.push(
        [
            cashier.op(
                "sale.void",
                "sale",
                sale_id,
                {"id": str(sale_id), "reason": "error de cobro", "authorization": {"pin": "2580"}},
            )
        ]
    )
    assert r["result"]["voided"] is True
