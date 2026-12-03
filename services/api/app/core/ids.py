"""Identificadores UUID versión 7 (RFC 9562): ordenables por tiempo y generables sin conexión.

Python 3.14 trae ``uuid.uuid7``; esta implementación cubre 3.12/3.13 con el mismo formato.
"""

import secrets
import time
from uuid import UUID

_MAX_MS = (1 << 48) - 1


def uuid7(unix_ms: int | None = None) -> UUID:
    """Genera un UUIDv7: 48 bits de milisegundos Unix + versión + 74 bits aleatorios."""
    ms = time.time_ns() // 1_000_000 if unix_ms is None else unix_ms
    if not 0 <= ms <= _MAX_MS:
        raise ValueError("marca de tiempo fuera de rango para UUIDv7")
    rand_a = secrets.randbits(12)
    rand_b = secrets.randbits(62)
    value = (ms << 80) | (0x7 << 76) | (rand_a << 64) | (0b10 << 62) | rand_b
    return UUID(int=value)


def uuid7_timestamp_ms(value: UUID) -> int:
    """Devuelve los milisegundos Unix codificados en un UUIDv7."""
    if value.version != 7:
        raise ValueError("no es un UUIDv7")
    return value.int >> 80
