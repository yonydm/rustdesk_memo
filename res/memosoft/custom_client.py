"""Generates the signed custom.txt for each MemosoftRemoto variant.

    python custom_client.py genkey <secret-key-file>        prints the public key
    python custom_client.py make <secret-key-file> <variant> <custom.txt>

The key pair is created per build: the public key is compiled into the binary
(MEMOSOFT_CUSTOM_CLIENT_PK) and the secret key only lives on the CI runner.
The unattended password comes from the MEMOSOFT_UNATTENDED_PASSWORD env var.
"""

import base64
import hashlib
import json
import os
import secrets
import string
import sys

from nacl.signing import SigningKey

INCOMING_ONLY = {
    "conn-type": "incoming",
    "disable-settings": "Y",
}

# Always light. The dark palette is ready too (flutter/lib/common/widgets/memosoft_design.dart).
LIGHT_THEME = {"theme": "light"}

# Login of the technicians (D:/dev/API, src/modules/remoto). The client appends /api/...
API_SERVER = os.environ.get("MEMOSOFT_API_SERVER") or "https://api.memosoft.ar/remoto"

VARIANTS = {
    "MemosoftRemoto-Soporte": {
        "override-settings": {**LIGHT_THEME, "api-server": API_SERVER},
    },
    "MemosoftRemoto": {
        **INCOMING_ONLY,
        "override-settings": {
            **LIGHT_THEME,
            "verification-method": "use-temporary-password",
        },
    },
    "MemosoftRemoto-Desatendido": {
        **INCOMING_ONLY,
        "override-settings": {
            **LIGHT_THEME,
            "verification-method": "use-permanent-password",
            "approve-mode": "password",
        },
    },
}


def preset_password(password: str) -> dict:
    alphabet = string.ascii_letters + string.digits
    salt = "".join(secrets.choice(alphabet) for _ in range(32))
    h1 = hashlib.sha256(password.encode() + salt.encode()).digest()
    return {"password": "00" + base64.b64encode(h1).decode(), "salt": salt}


def genkey(sk_path: str) -> None:
    sk = SigningKey.generate()
    with open(sk_path, "wb") as f:
        f.write(bytes(sk))
    print(base64.b64encode(bytes(sk.verify_key)).decode())


def make(sk_path: str, variant: str, out_path: str) -> None:
    with open(sk_path, "rb") as f:
        sk = SigningKey(f.read())
    config = {"app-name": variant, **VARIANTS[variant]}
    if variant.endswith("-Desatendido"):
        password = os.environ.get("MEMOSOFT_UNATTENDED_PASSWORD", "")
        if not password:
            sys.exit("MEMOSOFT_UNATTENDED_PASSWORD is empty")
        config.update(preset_password(password))
    signed = sk.sign(json.dumps(config).encode())
    assert json.loads(sk.verify_key.verify(bytes(signed))) == config
    with open(out_path, "w", newline="") as f:
        f.write(base64.b64encode(bytes(signed)).decode())


if __name__ == "__main__":
    if len(sys.argv) == 3 and sys.argv[1] == "genkey":
        genkey(sys.argv[2])
    elif len(sys.argv) == 5 and sys.argv[1] == "make":
        make(sys.argv[2], sys.argv[3], sys.argv[4])
    else:
        sys.exit(__doc__)
