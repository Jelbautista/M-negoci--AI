"""Negocios, miembros, invitaciones, dispositivos y PIN (F1-09; US-B-01, US-A-03, US-A-04, US-A-05)."""

from typing import Any
from uuid import uuid4

import psycopg
import pytest

from tests.conftest import ApiClient
from tests.helpers import Phone

pytestmark = [pytest.mark.db, pytest.mark.anyio]


async def owner_with_business(api: ApiClient) -> tuple[Phone, dict[str, Any]]:
    owner = Phone(api.new_client())
    await owner.login()
    return owner, await owner.create_business()


async def join_as(api: ApiClient, owner: Phone, role: str, business_id: str) -> Phone:
    r = await owner.client.post("/v1/members/invitations", json={"role_code": role}, headers=owner.auth)
    assert r.status_code == 201, r.text
    code = r.json()["code"]
    member = Phone(api.new_client())
    await member.login()
    r = await member.client.post("/v1/invitations/accept", json={"code": code}, headers=member.auth)
    assert r.status_code == 200, r.text
    assert r.json() == {"business_id": business_id, "role_code": role}
    r = await member.switch(business_id)
    assert r.status_code == 200, r.text
    return member


async def test_crear_negocio_entra_como_duenio(api: ApiClient) -> None:
    owner, created = await owner_with_business(api)
    assert created["role_code"] == "owner"
    assert created["device"]["device_code"] == 1
    assert created["tokens"]["business_id"] == created["business"]["id"]
    r = await owner.client.get("/v1/business", headers=owner.auth)
    assert r.status_code == 200
    assert r.json()["name"] == "Bodega Rosita"
    me = (await owner.client.get("/v1/me", headers=owner.auth)).json()
    assert [m["role_code"] for m in me["memberships"]] == ["owner"]


async def test_crear_negocio_es_idempotente_por_id(api: ApiClient) -> None:
    owner = Phone(api.new_client())
    await owner.login()
    business_id = str(uuid4())
    first = await owner.create_business(id=business_id)
    second = await owner.create_business(id=business_id)
    assert first["business"]["id"] == second["business"]["id"] == business_id
    assert first["device"]["device_code"] == second["device"]["device_code"] == 1


async def test_invitar_vendedor_y_permisos_por_rol(api: ApiClient) -> None:
    owner, created = await owner_with_business(api)
    bid = created["business"]["id"]
    cashier = await join_as(api, owner, "cashier", bid)

    assert (await cashier.client.get("/v1/business", headers=cashier.auth)).status_code == 200
    r = await cashier.client.get("/v1/members", headers=cashier.auth)
    assert r.status_code == 403
    assert r.json()["code"] == "authz.forbidden"
    assert r.json()["required_permission"] == "members.manage"

    devices = (await owner.client.get("/v1/devices", headers=owner.auth)).json()
    assert sorted(d["device_code"] for d in devices) == [1, 2]
    members = (await owner.client.get("/v1/members", headers=owner.auth)).json()
    assert sorted(m["role_code"] for m in members) == ["cashier", "owner"]


async def test_invitacion_no_se_reutiliza_y_duenio_no_es_invitable(api: ApiClient) -> None:
    owner, _ = await owner_with_business(api)
    r = await owner.client.post("/v1/members/invitations", json={"role_code": "cashier"}, headers=owner.auth)
    code = r.json()["code"]
    first = Phone(api.new_client())
    await first.login()
    assert (
        await first.client.post("/v1/invitations/accept", json={"code": code}, headers=first.auth)
    ).status_code == 200
    second = Phone(api.new_client())
    await second.login()
    r = await second.client.post("/v1/invitations/accept", json={"code": code}, headers=second.auth)
    assert r.status_code == 404
    assert r.json()["code"] == "members.invitation_invalid"
    r = await owner.client.post("/v1/members/invitations", json={"role_code": "owner"}, headers=owner.auth)
    assert r.status_code == 422


async def test_no_se_entra_a_un_negocio_ajeno(api: ApiClient) -> None:
    _, created = await owner_with_business(api)
    intruder = Phone(api.new_client())
    await intruder.login()
    r = await intruder.switch(created["business"]["id"])
    assert r.status_code == 403
    assert r.json()["code"] == "authz.forbidden"
    # Sin negocio activo, los endpoints de negocio piden elegir uno.
    r = await intruder.client.get("/v1/business", headers=intruder.auth)
    assert r.status_code == 409
    assert r.json()["code"] == "business.not_selected"


async def test_revocar_dispositivo_corta_el_acceso(api: ApiClient) -> None:
    """US-A-05: celular perdido."""
    owner, created = await owner_with_business(api)
    cashier = await join_as(api, owner, "cashier", created["business"]["id"])
    devices = (await owner.client.get("/v1/devices", headers=owner.auth)).json()
    target = next(d for d in devices if d["device_code"] == 2)

    r = await owner.client.post(
        f"/v1/devices/{target['id']}/revoke", json={"reason": "celular perdido"}, headers=owner.auth
    )
    assert r.status_code == 200
    assert r.json()["status"] == "revoked"

    r = await cashier.client.get("/v1/business", headers=cashier.auth)
    assert r.status_code == 403
    assert r.json()["code"] == "sync.device_revoked"
    r = await cashier.client.post("/v1/auth/refresh", json={"refresh_token": cashier.refresh_token})
    assert r.status_code == 403
    assert r.json()["code"] == "sync.device_revoked"
    # El dueño sigue operando.
    assert (await owner.client.get("/v1/business", headers=owner.auth)).status_code == 200


async def test_revocar_miembro_cierra_sus_sesiones(api: ApiClient) -> None:
    owner, created = await owner_with_business(api)
    cashier = await join_as(api, owner, "cashier", created["business"]["id"])
    members = (await owner.client.get("/v1/members", headers=owner.auth)).json()
    membership = next(m for m in members if m["role_code"] == "cashier")
    r = await owner.client.post(
        f"/v1/members/{membership['membership_id']}/revoke", json={}, headers=owner.auth
    )
    assert r.status_code == 204
    assert (await cashier.client.get("/v1/business", headers=cashier.auth)).status_code == 403
    r = await cashier.client.post("/v1/auth/refresh", json={"refresh_token": cashier.refresh_token})
    assert r.status_code == 401


async def test_no_se_quita_al_ultimo_duenio(api: ApiClient) -> None:
    owner, _ = await owner_with_business(api)
    members = (await owner.client.get("/v1/members", headers=owner.auth)).json()
    r = await owner.client.post(
        f"/v1/members/{members[0]['membership_id']}/revoke", json={}, headers=owner.auth
    )
    assert r.status_code == 409
    assert r.json()["code"] == "members.last_owner"


@pytest.mark.parametrize("pin", ["1111", "1234", "987654", "12", "abcd"])
async def test_pin_trivial_o_invalido_se_rechaza(api: ApiClient, pin: str) -> None:
    owner, _ = await owner_with_business(api)
    r = await owner.client.put("/v1/membership/pin", json={"pin": pin}, headers=owner.auth)
    assert r.status_code == 422


async def test_definir_pin(api: ApiClient, test_db: Any) -> None:
    owner, created = await owner_with_business(api)
    r = await owner.client.put("/v1/membership/pin", json={"pin": "2580"}, headers=owner.auth)
    assert r.status_code == 204
    me = (await owner.client.get("/v1/me", headers=owner.auth)).json()
    assert me["memberships"][0]["has_pin"] is True
    with psycopg.connect(test_db.admin_dsn) as conn:
        row = conn.execute(
            "SELECT pin_hash FROM memberships WHERE business_id = %s", (created["business"]["id"],)
        ).fetchone()
    assert row is not None
    assert row[0].startswith("scrypt$")
    assert "2580" not in row[0]


async def test_auditoria_de_las_operaciones(api: ApiClient, test_db: Any) -> None:
    owner, created = await owner_with_business(api)
    bid = created["business"]["id"]
    await join_as(api, owner, "admin", bid)
    with psycopg.connect(test_db.admin_dsn) as conn:
        actions = {r[0] for r in conn.execute("SELECT action FROM audit_logs WHERE business_id = %s", (bid,))}
    assert {"business.created", "device.registered", "member.invited", "member.joined"} <= actions
