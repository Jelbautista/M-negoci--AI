"""Sincronización (SYNC_STRATEGY §1–§6) contra la API real y PostgreSQL."""

import random
from datetime import UTC, datetime, timedelta
from decimal import Decimal
from typing import Any
from uuid import UUID, uuid4

import psycopg
import pytest

from app.core.ids import uuid7
from app.core.money import compute_line, sum_lines
from tests.conftest import ApiClient
from tests.helpers import Phone

pytestmark = [pytest.mark.db, pytest.mark.anyio]

T0 = datetime(2026, 12, 4, 10, 0, tzinfo=UTC)


class Device:
    """Un celular que encola operaciones con device_seq propio, como la app."""

    def __init__(self, phone: Phone, device_code: int) -> None:
        self.phone = phone
        self.device_code = device_code
        self.seq = 0
        self.sale_counter = 0

    def op(
        self, op_type: str, entity_type: str, entity_id: UUID, payload: dict[str, Any], at: datetime = T0
    ) -> dict[str, Any]:
        self.seq += 1
        return {
            "op_id": str(uuid7()),
            "device_seq": self.seq,
            "op_type": op_type,
            "entity_type": entity_type,
            "entity_id": str(entity_id),
            "occurred_at": at.isoformat(),
            "client_created_at": at.isoformat(),
            "payload": payload,
        }

    async def push(self, ops: list[dict[str, Any]]) -> list[dict[str, Any]]:
        r = await self.phone.client.post(
            "/v1/sync/push",
            json={"client_now": datetime.now(UTC).isoformat(), "operations": ops},
            headers=self.phone.auth,
        )
        assert r.status_code == 200, r.text
        results: list[dict[str, Any]] = r.json()["results"]
        return results

    async def pull(self, since: int = 0, limit: int = 500) -> dict[str, Any]:
        r = await self.phone.client.get(
            "/v1/sync/changes", params={"since": since, "limit": limit}, headers=self.phone.auth
        )
        assert r.status_code == 200, r.text
        body: dict[str, Any] = r.json()
        return body

    def product_op(
        self,
        name: str = "Gaseosa 500 ml",
        price: str = "2.5000",
        stock: str | None = "10.000",
        at: datetime = T0,
    ) -> tuple[dict[str, Any], UUID, UUID]:
        product, variant = uuid7(), uuid7()
        payload: dict[str, Any] = {
            "product": {"id": str(product), "name": name},
            "variants": [{"id": str(variant), "sale_price": price, "is_default": True}],
        }
        if stock is not None:
            payload["initial_stock"] = stock
        return self.op("product.upsert", "product", product, payload, at), product, variant

    def sale_op(
        self,
        lines: list[tuple[UUID, str, str]],
        pay: str | None = "auto",
        at: datetime = T0,
        customer_id: UUID | None = None,
        tamper: bool = False,
    ) -> tuple[dict[str, Any], UUID]:
        """``lines`` = [(variant, cantidad, precio)]. ``pay='auto'`` cobra el total en efectivo."""
        self.sale_counter += 1
        sale = uuid7()
        items, amounts = [], []
        for n, (variant, qty, price) in enumerate(lines, start=1):
            a = compute_line(Decimal(qty), Decimal(price), Decimal("0.18"))
            amounts.append(a)
            items.append(
                {
                    "id": str(uuid7()),
                    "line_no": n,
                    "variant_id": str(variant),
                    "description": "item",
                    "quantity": qty,
                    "unit_price": price,
                    "discount": "0.00",
                    "igv_affectation_code": "10",
                    "tax_rate": "0.1800",
                    "line_subtotal": str(a.subtotal),
                    "line_tax": str(a.tax),
                    "line_total": str(a.total),
                }
            )
        head = sum_lines(amounts)
        total = head.total + (Decimal("1.00") if tamper else 0)
        payload: dict[str, Any] = {
            "id": str(sale),
            "local_number": f"D{self.device_code:03d}-{self.sale_counter:06d}",
            "items": items,
            "totals": {
                "subtotal": str(head.subtotal),
                "tax_total": str(head.tax + (Decimal("1.00") if tamper else 0)),
                "total": str(total),
            },
            "payments": []
            if pay is None
            else [
                {
                    "id": str(uuid7()),
                    "method": "cash",
                    "amount": str(head.total if pay == "auto" else Decimal(pay)),
                }
            ],
        }
        if customer_id:
            payload["customer_id"] = str(customer_id)
        return self.op("sale.complete", "sale", sale, payload, at), sale


async def owner_device(api: ApiClient) -> Device:
    phone = Phone(api.new_client())
    await phone.login()
    created = await phone.create_business()
    return Device(phone, created["device"]["device_code"])


async def member_device(api: ApiClient, owner: Device, role: str) -> Device:
    r = await owner.phone.client.post(
        "/v1/members/invitations", json={"role_code": role}, headers=owner.phone.auth
    )
    code = r.json()["code"]
    phone = Phone(api.new_client())
    await phone.login()
    await phone.client.post("/v1/invitations/accept", json={"code": code}, headers=phone.auth)
    business_id = (await owner.phone.client.get("/v1/business", headers=owner.phone.auth)).json()["id"]
    r = await phone.switch(business_id)
    return Device(phone, r.json()["device"]["device_code"])


def stock_in(pull: dict[str, Any], variant: UUID) -> Decimal | None:
    for c in reversed(pull["changes"]):
        if c["entity_type"] == "stock_level" and c["entity_id"] == str(variant):
            return Decimal(c["data"]["levels"][0]["quantity"])
    return None


# ----------------------------------------------------------------------------------------------


async def test_alta_de_producto_con_stock_inicial_y_pull(api: ApiClient) -> None:
    d = await owner_device(api)
    op, _product, variant = d.product_op()
    [res] = await d.push([op])
    assert res["status"] == "applied"
    assert res["result"]["version"] == 1
    pull = await d.pull()
    kinds = [c["entity_type"] for c in pull["changes"]]
    assert "product" in kinds
    assert stock_in(pull, variant) == Decimal("10.000")
    prod = next(c["data"] for c in pull["changes"] if c["entity_type"] == "product")
    assert prod["variants"][0]["sale_price"] == "2.5000"
    assert prod["variants"][0]["avg_cost"] == "0.0000", "el dueño ve costos"


async def test_reenvio_es_idempotente(api: ApiClient, test_db: Any) -> None:
    d = await owner_device(api)
    op, _product, variant = d.product_op()
    sale, sale_id = d.sale_op([(variant, "2.000", "2.5000")])
    first = await d.push([op, sale])
    again = await d.push([op, sale])
    assert [r["status"] for r in first] == ["applied", "applied"]
    assert [r["status"] for r in again] == ["duplicate", "duplicate"]
    assert again[1]["result"] == first[1]["result"]
    with psycopg.connect(test_db.admin_dsn) as conn:
        assert conn.execute("SELECT count(*) FROM sales WHERE id = %s", (sale_id,)).fetchone() == (1,)
        moves = conn.execute(
            "SELECT count(*), sum(quantity) FROM inventory_movements WHERE variant_id = %s", (variant,)
        ).fetchone()
    assert moves == (2, Decimal("8.000")), "stock inicial + una sola venta"


async def test_mismo_op_id_con_otro_contenido_es_conflicto(api: ApiClient) -> None:
    d = await owner_device(api)
    op, _, _ = d.product_op()
    await d.push([op])
    tampered = {**op, "payload": {**op["payload"], "product": {**op["payload"]["product"], "name": "Otro"}}}
    [res] = await d.push([tampered])
    assert res["status"] == "rejected"
    assert res["error"]["code"] == "sync.op_conflict"


async def test_device_seq_reutilizado_es_conflicto(api: ApiClient) -> None:
    d = await owner_device(api)
    op1, _, _ = d.product_op()
    await d.push([op1])
    op2, _, _ = d.product_op(name="Pan")
    op2["device_seq"] = op1["device_seq"]
    [res] = await d.push([op2])
    assert res["error"]["code"] == "sync.seq_conflict"


async def test_venta_con_totales_alterados_se_rechaza_y_el_rechazo_se_recuerda(
    api: ApiClient, test_db: Any
) -> None:
    d = await owner_device(api)
    op, _, variant = d.product_op()
    await d.push([op])
    bad, sale_id = d.sale_op([(variant, "1.000", "2.5000")], tamper=True)
    [res] = await d.push([bad])
    assert res["status"] == "rejected"
    assert res["error"]["code"] == "sale.totals_mismatch"
    [again] = await d.push([bad])
    assert again["status"] == "duplicate"
    assert again["error"]["code"] == "sale.totals_mismatch"
    with psycopg.connect(test_db.admin_dsn) as conn:
        assert conn.execute("SELECT count(*) FROM sales WHERE id = %s", (sale_id,)).fetchone() == (0,)


async def test_dinero_como_numero_json_se_rechaza(api: ApiClient) -> None:
    d = await owner_device(api)
    op, _, _ = d.product_op()
    op["payload"]["variants"][0]["sale_price"] = 2.5
    [res] = await d.push([op])
    assert res["error"]["code"] == "validation.invalid"
    assert "texto decimal" in res["error"]["detail"]


async def test_e1_dos_celulares_venden_la_ultima_unidad(api: ApiClient) -> None:
    owner = await owner_device(api)
    cashier = await member_device(api, owner, "cashier")
    op, _, variant = owner.product_op(stock="1.000")
    await owner.push([op])
    s1, _ = owner.sale_op([(variant, "1.000", "2.5000")])
    s2, _ = cashier.sale_op([(variant, "1.000", "2.5000")])
    [r1] = await owner.push([s1])
    [r2] = await cashier.push([s2])
    assert r1["status"] == r2["status"] == "applied"
    assert "stock.negative" in r2["result"]["warnings"]
    assert stock_in(await owner.pull(), variant) == Decimal("-1.000")


async def test_fiado_exige_cliente(api: ApiClient) -> None:
    d = await owner_device(api)
    op, _, variant = d.product_op()
    await d.push([op])
    sale, _ = d.sale_op([(variant, "2.000", "2.5000")], pay="1.00")
    [res] = await d.push([sale])
    assert res["error"]["code"] == "payment.customer_required"


async def test_permisos_por_operacion(api: ApiClient) -> None:
    owner = await owner_device(api)
    cashier = await member_device(api, owner, "cashier")
    op, _, variant = owner.product_op()
    await owner.push([op])
    forbidden, _, _ = cashier.product_op(name="Producto pirata")
    [res] = await cashier.push([forbidden])
    assert res["error"]["code"] == "authz.forbidden"
    adjust = cashier.op(
        "inventory.adjust",
        "inventory_movement",
        (mid := uuid4()),
        {"id": str(mid), "variant_id": str(variant), "quantity": "-1.000", "reason": "damaged"},
    )
    [res] = await cashier.push([adjust])
    assert res["error"]["code"] == "authz.forbidden"
    sale, _ = cashier.sale_op([(variant, "1.000", "2.5000")])
    [res] = await cashier.push([sale])
    assert res["status"] == "applied", "la vendedora sí puede vender"


async def test_conflicto_de_precio_gana_el_rol_superior(api: ApiClient, test_db: Any) -> None:
    """E3: dueño y administrador cambian el precio sin conexión desde la misma versión."""
    owner = await owner_device(api)
    admin = await member_device(api, owner, "admin")
    op, product, variant = owner.product_op()
    await owner.push([op])

    def price_change(dev: Device, price: str, at: datetime, name: str | None = None) -> dict[str, Any]:
        prod: dict[str, Any] = {"id": str(product)}
        if name:
            prod["name"] = name
        return dev.op(
            "product.upsert",
            "product",
            product,
            {
                "product": prod,
                "variants": [{"id": str(variant), "sale_price": price}],
                "base_version": 1,
            },
            at,
        )

    [r1] = await owner.push([price_change(owner, "3.0000", T0 + timedelta(minutes=1))])
    [r2] = await admin.push([price_change(admin, "2.8000", T0 + timedelta(minutes=5), name="Gaseosa 600 ml")])
    assert r1["status"] == r2["status"] == "applied"
    assert "catalog.conflict_discarded" in r2["result"]["warnings"]
    pull = await owner.pull()
    prod = [c["data"] for c in pull["changes"] if c["entity_type"] == "product"][-1]
    assert prod["variants"][0]["sale_price"] == "3.0000", "prevalece el precio del dueño"
    assert prod["name"] == "Gaseosa 600 ml", "el nombre más reciente gana (LWW por occurred_at)"
    with psycopg.connect(test_db.admin_dsn) as conn:
        actions = [
            r[0]
            for r in conn.execute(
                "SELECT action FROM audit_logs WHERE entity_id IN (%s, %s)", (product, variant)
            )
        ]
    assert "catalog.change_discarded" in actions


async def test_e2_venta_con_precio_anterior_se_respeta(api: ApiClient) -> None:
    owner = await owner_device(api)
    cashier = await member_device(api, owner, "cashier")
    op, product, variant = owner.product_op()
    await owner.push([op])
    change = owner.op(
        "product.upsert",
        "product",
        product,
        {
            "product": {"id": str(product)},
            "variants": [{"id": str(variant), "sale_price": "3.0000"}],
            "base_version": 1,
        },
    )
    await owner.push([change])
    sale, _sale_id = cashier.sale_op([(variant, "1.000", "2.5000")])
    [res] = await cashier.push([sale])
    assert res["status"] == "applied"
    assert "sale.price_drift" in res["result"]["warnings"]
    assert res["result"]["total"] == "2.50"


async def test_numero_local_de_otro_dispositivo(api: ApiClient) -> None:
    d = await owner_device(api)
    op, _, variant = d.product_op()
    await d.push([op])
    sale, _ = d.sale_op([(variant, "1.000", "2.5000")])
    sale["payload"]["local_number"] = "D099-000001"
    [res] = await d.push([sale])
    assert res["error"]["code"] == "sale.local_number_invalid"


async def test_misma_venta_con_otro_op_id_no_se_duplica(api: ApiClient, test_db: Any) -> None:
    d = await owner_device(api)
    op, _, variant = d.product_op()
    await d.push([op])
    sale, _sale_id = d.sale_op([(variant, "1.000", "2.5000")])
    await d.push([sale])
    resent = {**sale, "op_id": str(uuid7()), "device_seq": d.seq + 1}
    d.seq += 1
    [res] = await d.push([resent])
    assert res["result"]["already_applied"] is True
    with psycopg.connect(test_db.admin_dsn) as conn:
        assert conn.execute(
            "SELECT count(*) FROM inventory_movements WHERE movement_type='sale' AND variant_id=%s",
            (variant,),
        ).fetchone() == (1,)


async def test_vendedora_no_ve_costos_ni_ventas_ajenas(api: ApiClient) -> None:
    owner = await owner_device(api)
    cashier = await member_device(api, owner, "cashier")
    op, _, variant = owner.product_op()
    await owner.push([op])
    s_owner, owner_sale = owner.sale_op([(variant, "1.000", "2.5000")])
    s_cashier, cashier_sale = cashier.sale_op([(variant, "1.000", "2.5000")])
    await owner.push([s_owner])
    await cashier.push([s_cashier])
    pull = await cashier.pull()
    sales = {c["entity_id"] for c in pull["changes"] if c["entity_type"] == "sale"}
    assert sales == {str(cashier_sale)}
    prod = next(c["data"] for c in pull["changes"] if c["entity_type"] == "product")
    assert "avg_cost" not in prod["variants"][0]
    sale = next(c["data"] for c in pull["changes"] if c["entity_type"] == "sale")
    assert "unit_cost" not in sale["items"][0]
    owner_sales = {c["entity_id"] for c in (await owner.pull())["changes"] if c["entity_type"] == "sale"}
    assert owner_sales == {str(owner_sale), str(cashier_sale)}


async def test_pull_paginado(api: ApiClient) -> None:
    d = await owner_device(api)
    ops = [d.product_op(name=f"Producto {i}", stock=None)[0] for i in range(5)]
    await d.push(ops)
    seen: list[str] = []
    since, pages = 0, 0
    while True:
        page = await d.pull(since=since, limit=2)
        pages += 1
        seen += [c["entity_id"] for c in page["changes"] if c["entity_type"] == "product"]
        since = page["next_since"]
        if not page["has_more"]:
            break
    assert len(set(seen)) == 5
    assert pages >= 3


async def test_ajuste_de_inventario(api: ApiClient) -> None:
    d = await owner_device(api)
    op, _, variant = d.product_op()
    await d.push([op])
    mid = uuid7()
    adjust = d.op(
        "inventory.adjust",
        "inventory_movement",
        mid,
        {"id": str(mid), "variant_id": str(variant), "quantity": "-2.000", "reason": "damaged"},
    )
    [res] = await d.push([adjust])
    assert res["result"]["stock"] == "8.000"
    no_reason = d.op(
        "inventory.adjust",
        "inventory_movement",
        (m2 := uuid7()),
        {"id": str(m2), "variant_id": str(variant), "quantity": "-1.000"},
    )
    [res] = await d.push([no_reason])
    assert res["error"]["code"] == "validation.invalid"


async def test_operacion_desconocida(api: ApiClient) -> None:
    d = await owner_device(api)
    [res] = await d.push([d.op("magic.spell", "thing", uuid4(), {})])
    assert res["error"]["code"] == "sync.unknown_op"


async def test_caos_reenvios_y_desorden_no_duplican(api: ApiClient, test_db: Any) -> None:
    """Mini batería de caos (TEST_PLAN §5, C1–C2): dos celulares, lotes reenviados 1–3 veces y en
    desorden. Invariantes: cada venta existe una sola vez y el stock es igual al kardex."""
    rng = random.Random(20261204)
    owner = await owner_device(api)
    cashier = await member_device(api, owner, "cashier")
    op, _, variant = owner.product_op(stock="100.000")
    await owner.push([op])
    expected_sales: set[UUID] = set()
    sold = Decimal("0")
    for _ in range(4):
        for dev in (owner, cashier):
            batch = []
            for _ in range(rng.randint(1, 4)):
                qty = Decimal(rng.randint(1, 3))
                sale, sale_id = dev.sale_op([(variant, f"{qty:.3f}", "2.5000")])
                batch.append(sale)
                expected_sales.add(sale_id)
                sold += qty
            for _ in range(rng.randint(1, 3)):
                shuffled = batch[:]
                rng.shuffle(shuffled)
                results = await dev.push(shuffled)
                assert {r["status"] for r in results} <= {"applied", "duplicate"}, results
    with psycopg.connect(test_db.admin_dsn) as conn:
        ids = {
            r[0]
            for r in conn.execute(
                "SELECT id FROM sales WHERE device_id IN (SELECT id FROM devices WHERE business_id = (SELECT business_id FROM product_variants WHERE id = %s))",
                (variant,),
            )
        }
        kardex = conn.execute(
            "SELECT sum(quantity) FROM inventory_movements WHERE variant_id = %s", (variant,)
        ).fetchone()
        stock = conn.execute("SELECT quantity FROM stock_levels WHERE variant_id = %s", (variant,)).fetchone()
    assert ids == expected_sales
    assert kardex is not None
    assert stock is not None
    assert kardex[0] == stock[0] == Decimal("100") - sold
