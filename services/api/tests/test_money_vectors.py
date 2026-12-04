"""La regla de dinero del servidor reproduce exactamente los vectores compartidos con la app (ADR-003).

La app ejecuta la misma comprobación en ``apps/mobile/test/money_vectors_test.dart``.
"""

import json
from decimal import Decimal
from pathlib import Path

from app.core.money import compute_line

VECTORS = Path(__file__).resolve().parents[3] / "shared" / "money_vectors.json"


def test_vectores_compartidos() -> None:
    data = json.loads(VECTORS.read_text())
    assert len(data["cases"]) >= 200
    mismatches = []
    for i, c in enumerate(data["cases"]):
        line = compute_line(
            Decimal(c["quantity"]), Decimal(c["unit_price"]), Decimal(c["tax_rate"]), Decimal(c["discount"])
        )
        got = (str(line.subtotal), str(line.tax), str(line.total))
        want = (c["line_subtotal"], c["line_tax"], c["line_total"])
        if got != want:
            mismatches.append((i, got, want))
    assert not mismatches, mismatches[:5]
