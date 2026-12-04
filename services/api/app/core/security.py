"""Primitivas criptográficas (sin I/O): tokens aleatorios, hashes con clave y hash de PIN.

* Códigos OTP, tokens de refresco y códigos de invitación se guardan como HMAC-SHA256 con la clave
  del servidor: una copia de la base no permite usarlos ni probar combinaciones sin la clave.
* El PIN (4–6 dígitos) usa scrypt con sal aleatoria por la baja entropía del secreto.
"""

import hashlib
import hmac
import secrets
import string

_SCRYPT_N, _SCRYPT_R, _SCRYPT_P = 2**14, 8, 1
_INVITE_ALPHABET = "".join(c for c in string.ascii_uppercase + string.digits if c not in "O0I1L")


def keyed_hash(secret_key: str, *parts: str) -> str:
    message = "\x1f".join(parts).encode()
    return hmac.new(secret_key.encode(), message, hashlib.sha256).hexdigest()


def new_otp_code() -> str:
    return f"{secrets.randbelow(10**6):06d}"


def new_opaque_token() -> str:
    return secrets.token_urlsafe(32)


def new_invitation_code() -> str:
    """Código de 8 caracteres legible (sin O/0/I/1/L) para compartir por WhatsApp."""
    return "".join(secrets.choice(_INVITE_ALPHABET) for _ in range(8))


def normalize_invitation_code(code: str) -> str:
    return code.strip().upper().replace("-", "").replace(" ", "")


def hash_pin(pin: str) -> str:
    salt = secrets.token_bytes(16)
    digest = hashlib.scrypt(pin.encode(), salt=salt, n=_SCRYPT_N, r=_SCRYPT_R, p=_SCRYPT_P)
    return f"scrypt${_SCRYPT_N}${_SCRYPT_R}${_SCRYPT_P}${salt.hex()}${digest.hex()}"


def verify_pin(pin: str, stored: str) -> bool:
    try:
        algo, n, r, p, salt_hex, digest_hex = stored.split("$")
    except ValueError:
        return False
    if algo != "scrypt":
        return False
    digest = hashlib.scrypt(pin.encode(), salt=bytes.fromhex(salt_hex), n=int(n), r=int(r), p=int(p))
    return hmac.compare_digest(digest.hex(), digest_hex)


def constant_time_equals(a: str, b: str) -> bool:
    return hmac.compare_digest(a.encode(), b.encode())
