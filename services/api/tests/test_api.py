"""Contrato de errores RFC 9457 y salud de la API."""

import httpx
import pytest
from fastapi import FastAPI
from pydantic import BaseModel

from app.core.errors import PROBLEM_JSON, AppError
from app.main import create_app

pytestmark = pytest.mark.anyio


class Echo(BaseModel):
    amount: str
    quantity: int


def _app() -> FastAPI:
    app = create_app()

    @app.post("/_test/validation")
    async def validation(body: Echo) -> Echo:
        return body

    @app.get("/_test/app-error")
    async def app_error() -> None:
        raise AppError(
            code="sale.totals_mismatch",
            title="Los totales de la venta no cuadran",
            status=422,
            detail="La suma de líneas (10.00) no coincide con el total (20.00).",
            user_message="Hubo un problema al calcular el total. Vuelve a abrir la venta.",
        )

    @app.get("/_test/boom")
    async def boom() -> None:
        raise RuntimeError("detalle interno que no debe filtrarse")

    return app


def _client(app: FastAPI) -> httpx.AsyncClient:
    transport = httpx.ASGITransport(app=app, raise_app_exceptions=False)
    return httpx.AsyncClient(transport=transport, base_url="http://test")


async def test_liveness() -> None:
    async with _client(_app()) as client:
        r = await client.get("/v1/health")
    assert r.status_code == 200
    assert r.json() == {"status": "ok", "environment": "test"}
    assert r.headers["x-request-id"].startswith("req_")


async def test_request_id_entrante_se_respeta() -> None:
    async with _client(_app()) as client:
        r = await client.get("/v1/health", headers={"X-Request-Id": "abc12345-from-app"})
    assert r.headers["x-request-id"] == "abc12345-from-app"


async def test_error_de_dominio_en_problem_json() -> None:
    async with _client(_app()) as client:
        r = await client.get("/_test/app-error")
    assert r.status_code == 422
    assert r.headers["content-type"] == PROBLEM_JSON
    body = r.json()
    assert body["code"] == "sale.totals_mismatch"
    assert body["type"].endswith("/sale.totals_mismatch")
    assert body["user_message"].startswith("Hubo un problema")
    assert body["request_id"] == r.headers["x-request-id"]


async def test_validacion_en_problem_json() -> None:
    async with _client(_app()) as client:
        r = await client.post("/_test/validation", json={"amount": "10.00", "quantity": "x"})
    assert r.status_code == 422
    body = r.json()
    assert body["code"] == "validation.invalid"
    assert body["errors"][0]["field"] == "quantity"


async def test_404_en_problem_json() -> None:
    async with _client(_app()) as client:
        r = await client.get("/no-existe")
    assert r.status_code == 404
    assert r.json()["code"] == "not_found"


async def test_error_interno_no_filtra_detalles() -> None:
    async with _client(_app()) as client:
        r = await client.get("/_test/boom")
    assert r.status_code == 500
    assert r.headers["content-type"] == PROBLEM_JSON
    assert r.json()["code"] == "internal.error"
    assert "detalle interno" not in r.text


async def test_openapi_publicado() -> None:
    async with _client(_app()) as client:
        r = await client.get("/v1/openapi.json")
    assert r.status_code == 200
    assert "/v1/health/ready" in r.json()["paths"]
