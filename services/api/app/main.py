"""Composición de la aplicación FastAPI."""

import re
from collections.abc import Awaitable, Callable

import structlog
from fastapi import FastAPI, Request, Response

from app.api import health
from app.core.config import get_settings
from app.core.errors import install_error_handlers
from app.core.ids import uuid7
from app.core.logging import configure_logging
from app.modules.businesses import api as businesses_api
from app.modules.identity import api as identity_api
from app.modules.identity import dev_api
from app.modules.sync import api as sync_api

_REQUEST_ID = re.compile(r"^[A-Za-z0-9_\-]{8,64}$")


def create_app() -> FastAPI:
    settings = get_settings()
    configure_logging(settings.log_level, settings.log_json)
    app = FastAPI(title=settings.api_title, version="0.1.0", openapi_url="/v1/openapi.json")
    install_error_handlers(app)

    @app.middleware("http")
    async def request_context(
        request: Request, call_next: Callable[[Request], Awaitable[Response]]
    ) -> Response:
        incoming = request.headers.get("x-request-id", "")
        request_id = incoming if _REQUEST_ID.match(incoming) else f"req_{uuid7().hex}"
        request.state.request_id = request_id
        structlog.contextvars.clear_contextvars()
        structlog.contextvars.bind_contextvars(request_id=request_id, path=request.url.path)
        response = await call_next(request)
        response.headers["X-Request-Id"] = request_id
        return response

    app.include_router(health.router)
    app.include_router(identity_api.router)
    app.include_router(businesses_api.router)
    app.include_router(sync_api.router)
    if settings.deploy_env in ("local", "test"):
        app.include_router(dev_api.router)
    return app


app = create_app()
