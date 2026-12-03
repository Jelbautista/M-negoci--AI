"""Dinero exacto y cálculo de impuestos por línea (ADR-003).

Reglas:
* Nunca coma flotante: solo ``Decimal`` construido desde ``str``/``int``/``Decimal``.
* Importes con 2 decimales, precios/costos unitarios con hasta 4, cantidades con hasta 3.
* Precio con impuestos incluidos. Por línea:
    line_total    = round2(quantity × unit_price) − discount
    line_subtotal = round2(line_total / (1 + tax_rate))
    line_tax      = line_total − line_subtotal
  Así ``subtotal + tax = total`` por construcción (igual que la restricción de la BD).
* Redondeo ROUND_HALF_UP. Las mismas reglas se implementan en Dart con vectores compartidos.
"""

from collections.abc import Iterable
from dataclasses import dataclass
from decimal import ROUND_HALF_UP, Decimal, InvalidOperation

CENT = Decimal("0.01")
_SCALES = {"money": 2, "unit_price": 4, "quantity": 3, "rate": 4}
MAX_AMOUNT = Decimal("999999999999.99")  # numeric(14,2)


class MoneyError(ValueError):
    """Valor monetario o cantidad inválida."""


def _parse(value: str | int | Decimal, kind: str) -> Decimal:
    if isinstance(value, (bool, float)):
        raise MoneyError(f"{kind}: no se aceptan float ni bool, use str o Decimal")
    try:
        d = Decimal(value)
    except (InvalidOperation, TypeError) as exc:
        raise MoneyError(f"{kind}: valor no numérico {value!r}") from exc
    if not d.is_finite():
        raise MoneyError(f"{kind}: valor no finito")
    scale = _SCALES[kind]
    exponent = d.as_tuple().exponent
    if not isinstance(exponent, int):  # pragma: no cover - finito garantizado arriba
        raise MoneyError(f"{kind}: valor no finito")
    if exponent < -scale:
        raise MoneyError(f"{kind}: admite como máximo {scale} decimales ({value!r})")
    return d.quantize(Decimal(1).scaleb(-scale))


def parse_money(value: str | int | Decimal) -> Decimal:
    """Importe con 2 decimales exactos. Rechaza más decimales en lugar de redondear en silencio."""
    return _parse(value, "money")


def parse_unit_price(value: str | int | Decimal) -> Decimal:
    return _parse(value, "unit_price")


def parse_quantity(value: str | int | Decimal) -> Decimal:
    return _parse(value, "quantity")


def parse_rate(value: str | int | Decimal) -> Decimal:
    return _parse(value, "rate")


def round2(value: Decimal) -> Decimal:
    return value.quantize(CENT, rounding=ROUND_HALF_UP)


@dataclass(frozen=True, slots=True)
class LineAmounts:
    subtotal: Decimal  # valor de venta (sin impuestos)
    tax: Decimal
    total: Decimal  # precio de venta (con impuestos)


def compute_line(
    quantity: Decimal, unit_price: Decimal, tax_rate: Decimal, discount: Decimal = Decimal("0.00")
) -> LineAmounts:
    """Calcula una línea de venta con precio que incluye impuestos."""
    if quantity <= 0:
        raise MoneyError("la cantidad debe ser mayor que cero")
    if unit_price < 0:
        raise MoneyError("el precio unitario no puede ser negativo")
    if discount < 0:
        raise MoneyError("el descuento no puede ser negativo")
    if not Decimal(0) <= tax_rate < 1:
        raise MoneyError("la tasa de impuesto debe estar entre 0 y 1")
    gross = round2(quantity * unit_price)
    if discount > gross:
        raise MoneyError("el descuento no puede superar el importe de la línea")
    total = gross - discount
    if total > MAX_AMOUNT:
        raise MoneyError("importe fuera de rango")
    subtotal = round2(total / (1 + tax_rate))
    return LineAmounts(subtotal=subtotal, tax=total - subtotal, total=total)


def sum_lines(lines: Iterable[LineAmounts]) -> LineAmounts:
    """Totales de cabecera = suma de líneas (igual que el trigger ``check_sale_totals``)."""
    subtotal = tax = total = Decimal("0.00")
    for line in lines:
        subtotal += line.subtotal
        tax += line.tax
        total += line.total
    return LineAmounts(subtotal=subtotal, tax=tax, total=total)


def format_money(value: Decimal) -> str:
    """Representación JSON del dinero: cadena con 2 decimales (``"10.00"``)."""
    return str(round2(value))
