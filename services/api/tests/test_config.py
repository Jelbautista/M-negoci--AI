"""Salvaguardas de entorno para facturación (INTEGRATION_PLAN §7)."""

import pytest
from pydantic import ValidationError

from app.core.config import Settings


def test_local_y_test_solo_admiten_proveedor_fake() -> None:
    for env in ("local", "test"):
        assert Settings(deploy_env=env, billing_provider="fake").billing_provider == "fake"
        with pytest.raises(ValidationError, match="solo se permite el proveedor"):
            Settings(deploy_env=env, billing_provider="pse_sandbox")


def test_proveedor_de_produccion_solo_en_produccion() -> None:
    with pytest.raises(ValidationError, match="solo se permite en producción"):
        Settings(deploy_env="staging", billing_provider="pse_production")
    assert Settings(deploy_env="production", billing_provider="pse_production").deploy_env == "production"


def test_produccion_no_admite_fake() -> None:
    with pytest.raises(ValidationError, match="no puede usar"):
        Settings(deploy_env="production", billing_provider="fake")


def test_staging_usa_sandbox() -> None:
    assert Settings(deploy_env="staging", billing_provider="pse_sandbox").billing_provider == "pse_sandbox"
