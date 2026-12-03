"""Errores de la API en formato ``application/problem+json`` (RFC 9457).

Cada error lleva un ``code`` estable que la app traduce a lenguaje simple
(docs/architecture/API_CONTRACTS.md §8). Nunca se exponen trazas ni detalles internos.
"""

from typing import Any

import structlog
from fastapi import FastAPI, Request
from fastapi.exceptions import RequestValidationError
from fastapi.responses import JSONResponse
from starlette.exceptions import HTTPException as StarletteHTTPException

PROBLEM_JSON = "application/problem+json"
ERRORS_BASE_URL = "https://docs.minegocio.example/errors/"

log = structlog.get_logger(__name__)


class AppError(Exception):
    """Error de dominio o de aplicación con código estable."""

    def __init__(
        self,
        code: str,
        title: str,
        status: int = 400,
        detail: str | None = None,
        user_message: str | None = None,
        extra: dict[str, Any] | None = None,
    ) -> None:
        super().__init__(title)
        self.code = code
        self.title = title
        self.status = status
        self.detail = detail
        self.user_message = user_message
        self.extra = extra or {}


def _request_id(request: Request) -> str | None:
    value = getattr(request.state, "request_id", None)
    return value if isinstance(value, str) else None


def problem_response(
    request: Request,
    *,
    code: str,
    title: str,
    status: int,
    detail: str | None = None,
    user_message: str | None = None,
    extra: dict[str, Any] | None = None,
) -> JSONResponse:
    body: dict[str, Any] = {
        "type": ERRORS_BASE_URL + code,
        "title": title,
        "status": status,
        "code": code,
    }
    if detail is not None:
        body["detail"] = detail
    if user_message is not None:
        body["user_message"] = user_message
    if extra:
        body.update(extra)
    request_id = _request_id(request)
    if request_id:
        body["request_id"] = request_id
    return JSONResponse(body, status_code=status, media_type=PROBLEM_JSON)


async def _app_error_handler(request: Request, exc: Exception) -> JSONResponse:
    assert isinstance(exc, AppError)  # noqa: S101  (registrado solo para AppError)
    return problem_response(
        request,
        code=exc.code,
        title=exc.title,
        status=exc.status,
        detail=exc.detail,
        user_message=exc.user_message,
        extra=exc.extra,
    )


async def _validation_handler(request: Request, exc: Exception) -> JSONResponse:
    assert isinstance(exc, RequestValidationError)  # noqa: S101
    errors = [
        {
            "field": ".".join(str(p) for p in err.get("loc", ()) if p != "body"),
            "message": err.get("msg", ""),
        }
        for err in exc.errors()
    ]
    return problem_response(
        request,
        code="validation.invalid",
        title="Datos inválidos",
        status=422,
        user_message="Revisa los datos marcados.",
        extra={"errors": errors},
    )


_HTTP_CODES = {
    404: "not_found",
    405: "method_not_allowed",
    401: "auth.required",
    403: "authz.forbidden",
}


async def _http_handler(request: Request, exc: Exception) -> JSONResponse:
    assert isinstance(exc, StarletteHTTPException)  # noqa: S101
    code = _HTTP_CODES.get(exc.status_code, f"http.{exc.status_code}")
    return problem_response(request, code=code, title=str(exc.detail), status=exc.status_code)


async def _unhandled_handler(request: Request, exc: Exception) -> JSONResponse:
    log.exception("unhandled_error", path=request.url.path)
    return problem_response(
        request,
        code="internal.error",
        title="Error interno",
        status=500,
        user_message="Algo salió mal de nuestro lado. Tus datos están a salvo; inténtalo de nuevo.",
    )


def install_error_handlers(app: FastAPI) -> None:
    app.add_exception_handler(AppError, _app_error_handler)
    app.add_exception_handler(RequestValidationError, _validation_handler)
    app.add_exception_handler(StarletteHTTPException, _http_handler)
    app.add_exception_handler(Exception, _unhandled_handler)
