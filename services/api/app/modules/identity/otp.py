"""Envío de códigos de verificación.

El proveedor real (SMS o WhatsApp) está pendiente de decisión (pregunta Q4). ``FakeOtpSender``
guarda el último código en memoria para desarrollo y pruebas; nunca se registra en los logs.
"""

from typing import Protocol

from app.core.config import get_settings


class OtpSender(Protocol):
    async def send(self, phone_e164: str, code: str, channel: str) -> None: ...


class FakeOtpSender:
    """Solo local/test. El código se consulta por el endpoint de desarrollo ``/v1/dev/otp``."""

    def __init__(self) -> None:
        self.last_codes: dict[str, str] = {}

    async def send(self, phone_e164: str, code: str, channel: str) -> None:
        self.last_codes[phone_e164] = code


_fake = FakeOtpSender()


def get_otp_sender() -> OtpSender:
    env = get_settings().deploy_env
    if env in ("local", "test"):
        return _fake
    raise RuntimeError(f"no hay proveedor de OTP configurado para '{env}' (pregunta Q4 pendiente)")


def get_fake_sender() -> FakeOtpSender:
    return _fake
