"""Tipos Pydantic para dinero y cantidades en los contratos (API_CONTRACTS §1).

El dinero viaja como **cadena decimal**. Se rechazan números JSON (float) y valores con más decimales
de los permitidos, en lugar de redondear en silencio.
"""

from decimal import Decimal
from typing import Annotated, Any

from pydantic import BeforeValidator, PlainSerializer

from app.core.money import MoneyError, parse_money, parse_quantity, parse_rate, parse_unit_price


def _strict(parser: Any) -> Any:
    def validate(value: Any) -> Decimal:
        if not isinstance(value, str):
            raise ValueError('los importes y cantidades se envían como texto decimal, p. ej. "10.00"')
        try:
            result: Decimal = parser(value)
        except MoneyError as exc:
            raise ValueError(str(exc)) from exc
        return result

    return BeforeValidator(validate)


_as_str = PlainSerializer(lambda d: str(d), return_type=str)

Money = Annotated[Decimal, _strict(parse_money), _as_str]
UnitPrice = Annotated[Decimal, _strict(parse_unit_price), _as_str]
Quantity = Annotated[Decimal, _strict(parse_quantity), _as_str]
Rate = Annotated[Decimal, _strict(parse_rate), _as_str]
