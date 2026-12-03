"""Los logs no contienen datos personales ni secretos (THREAT_MODEL TH-09)."""

import json

import pytest
import structlog

from app.core.logging import configure_logging


def test_enmascara_campos_sensibles_y_celulares(capsys: pytest.CaptureFixture[str]) -> None:
    configure_logging("INFO", json_output=True)
    structlog.get_logger().info(
        "otp_requested",
        phone_e164="+51987654321",
        doc_number="12345678",
        refresh_token="abc.def.ghi",
        note="cliente +51912345678 llamó",
        amount="10.00",
    )
    line = capsys.readouterr().out.strip().splitlines()[-1]
    data = json.loads(line)
    assert data["phone_e164"] == "***"
    assert data["doc_number"] == "***"
    assert data["refresh_token"] == "***"
    assert "912345678" not in data["note"]
    assert data["amount"] == "10.00"
    assert "987654321" not in line
    assert "12345678" not in line
