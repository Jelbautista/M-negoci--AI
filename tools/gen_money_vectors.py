"""Genera shared/money_vectors.json: casos de cálculo de líneas (ADR-003) que Python y Dart deben
reproducir exactamente. Ejecutar desde services/api:  uv run python ../../tools/gen_money_vectors.py

El archivo generado se versiona; las pruebas de ambos lados lo leen y comparan. Regenerarlo solo
cuando cambie deliberadamente la regla de cálculo (y registrar el cambio en un ADR).
"""

import json
import random
import sys
from decimal import Decimal
from pathlib import Path

from app.core.money import compute_line, round2

OUT = Path(__file__).resolve().parents[1] / "shared" / "money_vectors.json"
RATES = ["0", "0.10", "0.18"]


def case(q: str, p: str, r: str, d: str = "0.00", note: str = "") -> dict[str, str]:
    line = compute_line(Decimal(q), Decimal(p), Decimal(r), Decimal(d))
    return {
        "quantity": q, "unit_price": p, "tax_rate": r, "discount": d,
        "line_subtotal": str(line.subtotal), "line_tax": str(line.tax), "line_total": str(line.total),
        **({"note": note} if note else {}),
    }


def main() -> None:
    cases = [
        case("4.000", "2.5000", "0.18", note="ejemplo T03: 4 x 2.50"),
        case("1.000", "0.1000", "0.18", note="céntimos con IGV"),
        case("3.000", "0.3333", "0.18", note="precio unitario con 4 decimales"),
        case("0.333", "10.0000", "0.18", "0.33", note="cantidad fraccionaria + descuento"),
        case("1.000", "0.0050", "0.18", note="redondeo de medio céntimo hacia arriba"),
        case("1.000", "0.0049", "0.18", note="redondeo hacia abajo"),
        case("2.000", "1.1800", "0.18", note="precio con IGV exacto"),
        case("1.000", "100.0000", "0.10", note="tasa especial (dato de prueba, no norma)"),
        case("7.000", "3.5000", "0", note="tasa cero (Nuevo RUS / exonerado)"),
        case("1.000", "5.0000", "0.18", "5.00", note="descuento total"),
        case("9999.999", "99999.9999", "0.18", note="valores grandes"),
        case("0.001", "0.0001", "0.18", note="mínimos"),
        case("1.500", "4.2000", "0.18", "0.30", note="kilos con descuento"),
    ]
    rng = random.Random(20261204)  # semilla fija: el archivo es reproducible
    while len(cases) < 260:
        q = Decimal(rng.randint(1, 50_000)).scaleb(-3)
        p = Decimal(rng.randint(0, 5_000_000)).scaleb(-4)
        r = rng.choice(RATES)
        gross = round2(q * p)
        d = Decimal(rng.randint(0, int(gross * 100))).scaleb(-2) if rng.random() < 0.3 and gross > 0 else Decimal("0.00")
        cases.append(case(f"{q:.3f}", f"{p:.4f}", r, f"{d:.2f}"))
    OUT.write_text(json.dumps({"version": 1, "rule": "ADR-003", "cases": cases}, indent=1, ensure_ascii=False) + "\n")
    print(f"{len(cases)} casos -> {OUT}", file=sys.stderr)


if __name__ == "__main__":
    main()
