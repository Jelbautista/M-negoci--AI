"""Autenticación por código (US-A-01, US-A-02) contra la API real y PostgreSQL (F1-07)."""

from typing import Any

import httpx
import psycopg
import pytest

from tests.conftest import ApiClient
from tests.helpers import Phone

pytestmark = [pytest.mark.db, pytest.mark.anyio]


async def test_registro_completo_de_usuario_nuevo(api: ApiClient) -> None:
    phone = Phone(api.new_client())
    body = await phone.login()
    assert body["is_new_user"] is True
    assert body["tokens"]["business_id"] is None
    assert body["tokens"]["expires_in"] == 900

    me = await phone.client.get("/v1/me", headers=phone.auth)
    assert me.status_code == 200
    assert me.json()["memberships"] == []

    r = await phone.client.patch("/v1/me", json={"full_name": "Rosa Quispe"}, headers=phone.auth)
    assert r.status_code == 200
    assert r.json()["user"]["full_name"] == "Rosa Quispe"

    # Segundo ingreso del mismo número (otro celular): ya no es usuario nuevo.
    other = Phone(api.new_client(), phone_e164=phone.phone_e164)
    again = await other.login()
    assert again["is_new_user"] is False
    assert again["user"]["full_name"] == "Rosa Quispe"


async def test_codigo_incorrecto_cuenta_intentos_y_bloquea(api: ApiClient) -> None:
    phone = Phone(api.new_client())
    code = await phone.request_code()
    wrong = "000000" if code != "000000" else "111111"
    remaining = []
    for _ in range(5):
        r = await phone.client.post(
            "/v1/auth/verify", json={"phone_e164": phone.phone_e164, "code": wrong, "device": phone.device}
        )
        assert r.status_code == 400
        assert r.json()["code"] == "auth.otp_invalid"
        remaining.append(r.json()["attempts_remaining"])
    assert remaining == [4, 3, 2, 1, 0], "los intentos deben persistir aunque la respuesta sea un error"
    # Aun con el código correcto, tras 5 fallos queda bloqueado.
    r = await phone.client.post(
        "/v1/auth/verify", json={"phone_e164": phone.phone_e164, "code": code, "device": phone.device}
    )
    assert r.status_code == 429
    assert r.json()["code"] == "auth.otp_too_many_attempts"


async def test_limite_de_codigos_por_numero(api: ApiClient) -> None:
    phone = Phone(api.new_client())
    for _ in range(3):
        await phone.request_code()
    r = await phone.client.post("/v1/auth/otp", json={"phone_e164": phone.phone_e164})
    assert r.status_code == 429
    assert r.json()["code"] == "auth.otp_rate_limited"


async def test_limite_de_codigos_por_ip(api: ApiClient, monkeypatch: pytest.MonkeyPatch) -> None:
    from app.core import config

    monkeypatch.setenv("MINEGOCIO_OTP_MAX_PER_IP", "2")
    config.get_settings.cache_clear()
    client = api.new_client()  # misma IP para todos los números
    for _ in range(2):
        await Phone(client).request_code()
    r = await client.post("/v1/auth/otp", json={"phone_e164": Phone(client).phone_e164})
    assert r.status_code == 429


async def test_sin_codigo_vigente(api: ApiClient) -> None:
    phone = Phone(api.new_client())
    r = await phone.client.post(
        "/v1/auth/verify", json={"phone_e164": phone.phone_e164, "code": "123456", "device": phone.device}
    )
    assert r.status_code == 400
    assert r.json()["code"] == "auth.otp_expired"


@pytest.mark.parametrize("phone_e164", ["987654321", "+51 987", "+0987654321"])
async def test_formato_de_celular(api: ApiClient, phone_e164: str) -> None:
    r = await api.new_client().post("/v1/auth/otp", json={"phone_e164": phone_e164})
    assert r.status_code == 422
    assert r.json()["code"] == "validation.invalid"


async def test_rotacion_de_refresh_y_deteccion_de_reutilizacion(api: ApiClient) -> None:
    phone = Phone(api.new_client())
    await phone.login()
    first = phone.refresh_token

    r = await phone.client.post("/v1/auth/refresh", json={"refresh_token": first})
    assert r.status_code == 200
    second = r.json()["refresh_token"]
    assert second != first

    # Reutilizar el token ya rotado revoca toda la familia (posible robo).
    r = await phone.client.post("/v1/auth/refresh", json={"refresh_token": first})
    assert r.status_code == 401
    assert r.json()["code"] == "auth.refresh_reused"
    r = await phone.client.post("/v1/auth/refresh", json={"refresh_token": second})
    assert r.status_code == 401
    assert r.json()["code"] == "auth.refresh_revoked"


async def test_logout_cierra_la_sesion(api: ApiClient) -> None:
    phone = Phone(api.new_client())
    await phone.login()
    r = await phone.client.post("/v1/auth/logout", headers=phone.auth)
    assert r.status_code == 204
    r = await phone.client.post("/v1/auth/refresh", json={"refresh_token": phone.refresh_token})
    assert r.status_code == 401


@pytest.mark.parametrize(
    ("headers", "code"),
    [
        ({}, "auth.required"),
        ({"Authorization": "Bearer no.es.un.jwt"}, "auth.token_invalid"),
        ({"Authorization": "Basic abc"}, "auth.required"),
    ],
)
async def test_endpoints_protegidos_rechazan_sin_token_valido(
    api: ApiClient, headers: dict[str, str], code: str
) -> None:
    r = await api.new_client().get("/v1/me", headers=headers)
    assert r.status_code == 401
    assert r.json()["code"] == code


async def test_token_firmado_con_otra_clave_es_rechazado(api: ApiClient) -> None:
    import jwt

    phone = Phone(api.new_client())
    await phone.login()
    assert phone.access_token
    claims: dict[str, Any] = jwt.decode(phone.access_token, options={"verify_signature": False})
    forged = jwt.encode(claims, "otra-clave-que-no-es-la-del-servidor-1234567890", algorithm="HS256")
    r = await phone.client.get("/v1/me", headers={"Authorization": f"Bearer {forged}"})
    assert r.status_code == 401


async def test_solo_se_guardan_hashes(api: ApiClient, test_db: Any) -> None:
    phone = Phone(api.new_client())
    code = await phone.request_code()
    await phone.login()
    with psycopg.connect(test_db.admin_dsn) as conn:
        hashes = [
            r[0]
            for r in conn.execute(
                "SELECT code_hash FROM otp_challenges WHERE phone_e164 = %s", (phone.phone_e164,)
            )
        ]
        tokens = [r[0] for r in conn.execute("SELECT token_hash FROM refresh_tokens")]
    assert code not in hashes
    assert all(len(h) == 64 for h in hashes)
    assert phone.refresh_token not in tokens


async def test_endpoint_de_desarrollo_no_existe_fuera_de_local_y_test(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    from app.core import config

    monkeypatch.setenv("MINEGOCIO_DEPLOY_ENV", "staging")
    monkeypatch.setenv("MINEGOCIO_BILLING_PROVIDER", "pse_sandbox")
    monkeypatch.setenv("MINEGOCIO_SECRET_KEY", "k" * 48)
    config.get_settings.cache_clear()
    try:
        from app.main import create_app

        transport = httpx.ASGITransport(app=create_app())
        async with httpx.AsyncClient(transport=transport, base_url="http://test") as client:
            r = await client.get("/v1/dev/otp", params={"phone_e164": "+51987654321"})
        assert r.status_code == 404
    finally:
        config.get_settings.cache_clear()
