"""Tokens de acceso (JWT HS256, 15 min) firmados con la clave del servidor."""

from dataclasses import dataclass
from datetime import UTC, datetime, timedelta
from uuid import UUID

import jwt

from app.core.config import get_settings
from app.core.ids import uuid7

ISSUER = "minegocio"
AUDIENCE = "minegocio-app"


@dataclass(frozen=True, slots=True)
class Principal:
    user_id: UUID
    device_id: UUID
    family_id: UUID
    business_id: UUID | None


def issue_access_token(principal: Principal, now: datetime | None = None) -> str:
    settings = get_settings()
    issued = now or datetime.now(UTC)
    claims = {
        "iss": ISSUER,
        "aud": AUDIENCE,
        "sub": str(principal.user_id),
        "did": str(principal.device_id),
        "fam": str(principal.family_id),
        "bid": str(principal.business_id) if principal.business_id else None,
        "iat": int(issued.timestamp()),
        "exp": int((issued + timedelta(seconds=settings.access_token_ttl_seconds)).timestamp()),
        "jti": uuid7().hex,
    }
    return jwt.encode(claims, settings.secret_key, algorithm="HS256")


class InvalidToken(Exception):
    pass


def decode_access_token(token: str) -> Principal:
    try:
        claims = jwt.decode(
            token,
            get_settings().secret_key,
            algorithms=["HS256"],
            audience=AUDIENCE,
            issuer=ISSUER,
            leeway=10,
            options={"require": ["exp", "iat", "sub", "did", "fam"]},
        )
        bid = claims.get("bid")
        return Principal(
            user_id=UUID(claims["sub"]),
            device_id=UUID(claims["did"]),
            family_id=UUID(claims["fam"]),
            business_id=UUID(bid) if bid else None,
        )
    except (jwt.PyJWTError, ValueError, KeyError) as exc:
        raise InvalidToken(str(exc)) from exc
