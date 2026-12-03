"""Logging estructurado (JSON) sin datos personales (THREAT_MODEL TH-09).

* Campos sensibles conocidos (celular, documento, correo, PIN, tokens) se enmascaran.
* En textos libres se enmascaran números de celular en formato E.164.
"""

import logging
import re
import sys
from collections.abc import MutableMapping
from typing import Any

import structlog

SENSITIVE_KEYS = frozenset(
    {
        "phone",
        "phone_e164",
        "email",
        "doc_number",
        "ruc",
        "dni",
        "pin",
        "password",
        "token",
        "access_token",
        "refresh_token",
        "authorization",
        "otp",
        "code_otp",
    }
)
_E164 = re.compile(r"\+\d{8,15}")
MASK = "***"


def _mask_text(value: str) -> str:
    return _E164.sub(lambda m: m.group(0)[:3] + MASK + m.group(0)[-2:], value)


def redact_sensitive(
    _logger: Any, _method: str, event_dict: MutableMapping[str, Any]
) -> MutableMapping[str, Any]:
    """Procesador de structlog que elimina datos personales y secretos."""
    for key, value in list(event_dict.items()):
        if key.lower() in SENSITIVE_KEYS:
            event_dict[key] = MASK
        elif isinstance(value, str):
            event_dict[key] = _mask_text(value)
    return event_dict


def configure_logging(level: str = "INFO", json_output: bool = True) -> None:
    processors: list[Any] = [
        structlog.contextvars.merge_contextvars,
        structlog.processors.add_log_level,
        structlog.processors.TimeStamper(fmt="iso", utc=True),
        redact_sensitive,
        structlog.processors.format_exc_info,
    ]
    processors.append(structlog.processors.JSONRenderer() if json_output else structlog.dev.ConsoleRenderer())
    structlog.configure(
        processors=processors,
        wrapper_class=structlog.make_filtering_bound_logger(logging.getLevelName(level.upper())),
        logger_factory=structlog.PrintLoggerFactory(file=sys.stdout),
        cache_logger_on_first_use=False,
    )
