"""Salvaguardas de entorno para facturación (INTEGRATION_PLAN §7)."""

import pytest
from pydantic import ValidationError

from app.core.config import DEV_SECRET_KEY, Settings

KEY = "k" * 48


def test_local_y_test_solo_admiten_proveedor_fake() -> None:
    for env in ("local", "test"):
        assert Settings(deploy_env=env, billing_provider="fake").billing_provider == "fake"
        with pytest.raises(ValidationError, match="solo se permite el proveedor"):
            Settings(deploy_env=env, billing_provider="pse_sandbox")


def test_proveedor_de_produccion_solo_en_produccion() -> None:
    with pytest.raises(ValidationError, match="solo se permite en producción"):
        Settings(deploy_env="staging", billing_provider="pse_production", secret_key=KEY)
    assert (
        Settings(deploy_env="production", billing_provider="pse_production", secret_key=KEY).deploy_env
        == "production"
    )


def test_produccion_no_admite_fake() -> None:
    with pytest.raises(ValidationError, match="no puede usar"):
        Settings(deploy_env="production", billing_provider="fake", secret_key=KEY)


def test_staging_usa_sandbox() -> None:
    assert (
        Settings(deploy_env="staging", billing_provider="pse_sandbox", secret_key=KEY).billing_provider
        == "pse_sandbox"
    )


@pytest.mark.parametrize("env", ["staging", "production"])
def test_staging_y_produccion_exigen_clave_propia(env: str) -> None:
    provider = "pse_production" if env == "production" else "pse_sandbox"
    with pytest.raises(ValidationError, match="MINEGOCIO_SECRET_KEY"):
        Settings(deploy_env=env, billing_provider=provider)  # clave de desarrollo por defecto
    with pytest.raises(ValidationError, match="MINEGOCIO_SECRET_KEY"):
        Settings(deploy_env=env, billing_provider=provider, secret_key="corta")
    assert Settings(deploy_env=env, billing_provider=provider, secret_key=KEY).secret_key == KEY


def test_local_admite_clave_de_desarrollo() -> None:
    assert Settings(deploy_env="local").secret_key == DEV_SECRET_KEY
