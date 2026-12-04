"""Endpoint SOLO de desarrollo: devuelve el último código enviado por el proveedor falso.

Se monta únicamente con MINEGOCIO_DEPLOY_ENV = local o test (ver ``app.main``), y una prueba
verifica que no existe en staging ni en producción.
"""

from fastapi import APIRouter, Depends, Query
from pydantic import BaseModel

from app.api.deps import public
from app.core.errors import AppError
from app.modules.identity.otp import get_fake_sender
from app.modules.identity.schemas import PHONE_PATTERN

router = APIRouter(prefix="/v1/dev", tags=["solo desarrollo"])


class DevOtpOut(BaseModel):
    phone_e164: str
    code: str


@router.get("/otp", response_model=DevOtpOut, dependencies=[Depends(public)])
async def last_otp(phone_e164: str = Query(pattern=PHONE_PATTERN)) -> DevOtpOut:
    code = get_fake_sender().last_codes.get(phone_e164)
    if code is None:
        raise AppError(code="not_found", title="No hay código para ese número", status=404)
    return DevOtpOut(phone_e164=phone_e164, code=code)
