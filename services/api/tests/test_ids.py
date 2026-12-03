from uuid import UUID

import pytest

from app.core.ids import uuid7, uuid7_timestamp_ms


def test_version_y_variante() -> None:
    value = uuid7()
    assert value.version == 7
    assert value.variant == "specified in RFC 4122"


def test_codifica_la_marca_de_tiempo() -> None:
    assert uuid7_timestamp_ms(uuid7(1_764_720_000_123)) == 1_764_720_000_123


def test_ordenable_por_tiempo() -> None:
    values = [uuid7(ms) for ms in (1_000, 2_000, 3_000, 1_000_000_000_000)]
    assert values == sorted(values)
    assert [str(v) for v in values] == sorted(str(v) for v in values)


def test_unicidad_en_el_mismo_milisegundo() -> None:
    assert len({uuid7(5_000) for _ in range(10_000)}) == 10_000


def test_rechaza_fuera_de_rango_y_otras_versiones() -> None:
    with pytest.raises(ValueError, match="fuera de rango"):
        uuid7(-1)
    with pytest.raises(ValueError, match="UUIDv7"):
        uuid7_timestamp_ms(UUID(int=0, version=4))
