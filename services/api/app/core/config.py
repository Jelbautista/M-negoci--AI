"""Configuración por entorno.

Las variables se leen con prefijo ``MINEGOCIO_``. Las salvaguardas de entorno son parte de la
defensa en profundidad contra el envío de comprobantes reales fuera de producción
(docs/sunat/INTEGRATION_PLAN.md §7).
"""

from functools import lru_cache
from typing import Literal

from pydantic import model_validator
from pydantic_settings import BaseSettings, SettingsConfigDict

DeployEnv = Literal["local", "test", "staging", "production"]
BillingProviderName = Literal["fake", "pse_sandbox", "pse_production"]


class Settings(BaseSettings):
    model_config = SettingsConfigDict(env_prefix="MINEGOCIO_", extra="ignore")

    deploy_env: DeployEnv = "local"
    database_url: str = "postgresql+psycopg://minegocio_app:minegocio_app@localhost:5432/minegocio"
    log_level: str = "INFO"
    log_json: bool = True
    billing_provider: BillingProviderName = "fake"
    api_title: str = "MiNegocio AI API"

    @model_validator(mode="after")
    def _guard_billing_environment(self) -> "Settings":
        if self.deploy_env in ("local", "test") and self.billing_provider != "fake":
            raise ValueError(
                f"en el entorno '{self.deploy_env}' solo se permite el proveedor de facturación 'fake'"
            )
        if self.billing_provider == "pse_production" and self.deploy_env != "production":
            raise ValueError("el proveedor de facturación de producción solo se permite en producción")
        if self.deploy_env == "production" and self.billing_provider == "fake":
            raise ValueError("producción no puede usar el proveedor de facturación 'fake'")
        return self


@lru_cache
def get_settings() -> Settings:
    return Settings()
