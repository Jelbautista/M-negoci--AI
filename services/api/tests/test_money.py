"""Reglas de dinero (ADR-003): ejemplos conocidos + pruebas de propiedades con Hypothesis."""

from decimal import Decimal

import pytest
from hypothesis import given
from hypothesis import strategies as st

from app.core.money import (
    LineAmounts,
    MoneyError,
    compute_line,
    format_money,
    parse_money,
    parse_quantity,
    parse_unit_price,
    round2,
    sum_lines,
)

IGV = Decimal("0.18")


def test_ejemplo_de_fase0_t03() -> None:
    """4 x S/ 2.50 = S/ 10.00 -> valor S/ 8.47 + IGV S/ 1.53 (misma cifra que la aserción T03)."""
    line = compute_line(Decimal("4.000"), Decimal("2.5000"), IGV)
    assert line == LineAmounts(Decimal("8.47"), Decimal("1.53"), Decimal("10.00"))


def test_tasa_cero_no_genera_impuesto() -> None:
    line = compute_line(Decimal("3"), Decimal("1.10"), Decimal("0"))
    assert line == LineAmounts(Decimal("3.30"), Decimal("0.00"), Decimal("3.30"))


def test_redondeo_half_up() -> None:
    assert round2(Decimal("0.005")) == Decimal("0.01")
    assert round2(Decimal("2.345")) == Decimal("2.35")
    # 0.333 kg x S/ 10.0000 = 3.33; descuento 0.33 -> 3.00
    line = compute_line(Decimal("0.333"), Decimal("10"), IGV, Decimal("0.33"))
    assert line.total == Decimal("3.00")


@pytest.mark.parametrize("bad", [0.1, 1.5, True])
def test_rechaza_float_y_bool(bad: object) -> None:
    with pytest.raises(MoneyError):
        parse_money(bad)  # type: ignore[arg-type]


def test_rechaza_decimales_de_mas_en_vez_de_redondear() -> None:
    with pytest.raises(MoneyError):
        parse_money("10.005")
    with pytest.raises(MoneyError):
        parse_quantity("1.0005")
    assert parse_unit_price("0.0833") == Decimal("0.0833")
    assert format_money(parse_money("10")) == "10.00"


@pytest.mark.parametrize("value", ["NaN", "Infinity", "abc", ""])
def test_rechaza_valores_no_finitos_o_no_numericos(value: str) -> None:
    with pytest.raises(MoneyError):
        parse_money(value)


def test_validaciones_de_linea() -> None:
    with pytest.raises(MoneyError):
        compute_line(Decimal("0"), Decimal("1"), IGV)
    with pytest.raises(MoneyError):
        compute_line(Decimal("1"), Decimal("-1"), IGV)
    with pytest.raises(MoneyError):
        compute_line(Decimal("1"), Decimal("1.00"), IGV, Decimal("1.01"))
    with pytest.raises(MoneyError):
        compute_line(Decimal("1"), Decimal("1"), Decimal("1"))


quantities = st.decimals(min_value=Decimal("0.001"), max_value=Decimal("9999.999"), places=3)
prices = st.decimals(min_value=Decimal("0"), max_value=Decimal("99999.9999"), places=4)
rates = st.sampled_from([Decimal("0"), Decimal("0.10"), Decimal("0.18")])


@st.composite
def lines(draw: st.DrawFn) -> LineAmounts:
    q, p, r = draw(quantities), draw(prices), draw(rates)
    gross = round2(q * p)
    discount = draw(st.decimals(min_value=Decimal("0"), max_value=gross, places=2))
    return compute_line(q, p, r, discount)


def _two_decimals(d: Decimal) -> bool:
    return d.as_tuple().exponent == -2


@given(quantities, prices, rates)
def test_propiedad_valor_mas_impuesto_es_total(q: Decimal, p: Decimal, r: Decimal) -> None:
    line = compute_line(q, p, r)
    assert line.subtotal + line.tax == line.total
    assert line.total == round2(q * p)
    assert line.tax >= 0
    assert line.subtotal >= 0
    assert all(_two_decimals(x) for x in (line.subtotal, line.tax, line.total))
    if r == 0:
        assert line.tax == 0


@given(quantities, prices, rates)
def test_propiedad_impuesto_cercano_al_teorico(q: Decimal, p: Decimal, r: Decimal) -> None:
    """El impuesto redondeado difiere del teórico en menos de medio céntimo + error de redondeo."""
    line = compute_line(q, p, r)
    theoretical = line.total - line.total / (1 + r)
    assert abs(line.tax - theoretical) <= Decimal("0.005")


@given(st.lists(lines(), min_size=1, max_size=30))
def test_propiedad_cabecera_es_suma_de_lineas(items: list[LineAmounts]) -> None:
    head = sum_lines(items)
    assert head.subtotal + head.tax == head.total
    assert head.total == sum((i.total for i in items), Decimal("0.00"))
