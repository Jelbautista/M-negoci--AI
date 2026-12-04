"""Todo endpoint declara su acceso (THREAT_MODEL §6.2): público, autenticado o con permiso."""

from collections.abc import Callable, Iterator
from typing import Any

from fastapi.dependencies.models import Dependant
from fastapi.routing import APIRoute

from app.main import create_app
from app.modules.identity.permissions import has_permission

# Rutas que FastAPI genera para la documentación (no tocan datos).
DOC_PATHS = {"/v1/openapi.json", "/docs", "/docs/oauth2-redirect", "/redoc"}
PUBLIC_ALLOWLIST = {
    "/v1/health",
    "/v1/health/ready",
    "/v1/auth/otp",
    "/v1/auth/verify",
    "/v1/auth/refresh",
    "/v1/dev/otp",
}


def walk(routes: list[Any]) -> Iterator[APIRoute]:
    for route in routes:
        if isinstance(route, APIRoute):
            yield route
        elif hasattr(route, "original_router"):  # routers incluidos (FastAPI >= 0.16x)
            yield from walk(route.original_router.routes)


def calls(dep: Dependant) -> Iterator[Callable[..., Any]]:
    if dep.call is not None:
        yield dep.call
    for sub in dep.dependencies:
        yield from calls(sub)


def access_of(route: APIRoute) -> set[str]:
    return {a for c in calls(route.dependant) if (a := getattr(c, "__access__", None))}


def test_todas_las_rutas_declaran_acceso() -> None:
    routes = [r for r in walk(create_app().routes) if r.path not in DOC_PATHS]
    assert len(routes) >= 19
    missing = [f"{sorted(r.methods)} {r.path}" for r in routes if not access_of(r)]
    assert not missing, f"rutas sin acceso declarado: {missing}"


def test_solo_las_rutas_previstas_son_publicas() -> None:
    public = {r.path for r in walk(create_app().routes) if "public" in access_of(r)}
    assert public == PUBLIC_ALLOWLIST


def test_rutas_publicas_no_mezclan_otros_accesos() -> None:
    for r in walk(create_app().routes):
        access = access_of(r)
        if "public" in access:
            assert access == {"public"}, r.path


def test_permisos_con_comodines() -> None:
    assert has_permission(["*"], "members.manage")
    assert has_permission(["sales.*"], "sales.create")
    assert not has_permission(["sales.*"], "salesx.create")
    assert not has_permission(["sales.read"], "sales.create")
    assert not has_permission([], "sales.read")
