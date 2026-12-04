"""Ayudas para pruebas de la API: un "celular" que inicia sesión y opera."""

from dataclasses import dataclass, field
from typing import Any
from uuid import UUID, uuid4

import httpx

from tests.conftest import random_phone


@dataclass
class Phone:
    client: httpx.AsyncClient
    phone_e164: str = field(default_factory=random_phone)
    install_id: UUID = field(default_factory=uuid4)
    access_token: str | None = None
    refresh_token: str | None = None

    @property
    def device(self) -> dict[str, Any]:
        return {
            "id": str(self.install_id),
            "name": "Celular de prueba",
            "platform": "android",
            "app_version": "0.1.0",
        }

    @property
    def auth(self) -> dict[str, str]:
        assert self.access_token
        return {"Authorization": f"Bearer {self.access_token}"}

    def take_tokens(self, tokens: dict[str, Any]) -> None:
        self.access_token = tokens["access_token"]
        self.refresh_token = tokens["refresh_token"]

    async def request_code(self) -> str:
        r = await self.client.post(
            "/v1/auth/otp", json={"phone_e164": self.phone_e164, "channel": "whatsapp"}
        )
        assert r.status_code == 202, r.text
        r = await self.client.get("/v1/dev/otp", params={"phone_e164": self.phone_e164})
        assert r.status_code == 200, r.text
        code: str = r.json()["code"]
        return code

    async def login(self) -> dict[str, Any]:
        code = await self.request_code()
        r = await self.client.post(
            "/v1/auth/verify", json={"phone_e164": self.phone_e164, "code": code, "device": self.device}
        )
        assert r.status_code == 200, r.text
        body: dict[str, Any] = r.json()
        self.take_tokens(body["tokens"])
        return body

    async def create_business(self, name: str = "Bodega Rosita", **extra: Any) -> dict[str, Any]:
        payload = {"name": name, "business_type": "bodega", "device": self.device, **extra}
        r = await self.client.post("/v1/businesses", json=payload, headers=self.auth)
        assert r.status_code in (200, 201), r.text
        body: dict[str, Any] = r.json()
        self.take_tokens(body["tokens"])
        return body

    async def switch(self, business_id: str) -> httpx.Response:
        r = await self.client.post(
            "/v1/auth/switch-business",
            json={"business_id": business_id, "device": self.device},
            headers=self.auth,
        )
        if r.status_code == 200:
            self.take_tokens(r.json()["tokens"])
        return r
