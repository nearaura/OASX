from __future__ import annotations

import base64
import os
from pathlib import Path

from cryptography.exceptions import InvalidSignature
from cryptography.hazmat.primitives import serialization
from cryptography.hazmat.primitives.asymmetric.ed25519 import (
    Ed25519PrivateKey,
    Ed25519PublicKey,
)

from release_core.models import (
    ReleaseError,
    SignatureError,
    UPDATE_PUBLIC_KEY_B64,
)

def _b64_signature(data: bytes) -> str:
    key = _signing_key()
    return base64.b64encode(key.sign(data)).decode("ascii")


def _load_public_key() -> Ed25519PublicKey:
    return Ed25519PublicKey.from_public_bytes(base64.b64decode(UPDATE_PUBLIC_KEY_B64))


def verify_signature(data: bytes, signature_b64: str) -> None:
    try:
        _load_public_key().verify(base64.b64decode(signature_b64.strip()), data)
    except (InvalidSignature, ValueError) as error:
        raise SignatureError("更新清单签名校验失败。") from error


def _signing_key() -> Ed25519PrivateKey:
    raw = os.environ.get("OASX_UPDATE_SIGNING_KEY", "").strip()
    pem = os.environ.get("OASX_UPDATE_SIGNING_KEY_PEM", "").strip()
    key_file = os.environ.get("OASX_UPDATE_SIGNING_KEY_FILE", "").strip()
    if raw:
        try:
            return Ed25519PrivateKey.from_private_bytes(base64.b64decode(raw))
        except ValueError as error:
            raise ReleaseError("OASX_UPDATE_SIGNING_KEY 不是合法的 base64 Ed25519 种子。") from error
    if pem:
        try:
            return serialization.load_pem_private_key(pem.encode("utf-8"), password=None)
        except ValueError as error:
            raise ReleaseError("OASX_UPDATE_SIGNING_KEY_PEM 不是合法的 Ed25519 私钥。") from error
    if key_file:
        data = Path(key_file).read_bytes()
        if len(data) == 32:
            return Ed25519PrivateKey.from_private_bytes(data)
        try:
            return serialization.load_pem_private_key(data, password=None)
        except ValueError as error:
            raise ReleaseError(f"无法读取签名私钥文件：{key_file}") from error
    raise ReleaseError(
        "未提供签名私钥，请设置 OASX_UPDATE_SIGNING_KEY 或 OASX_UPDATE_SIGNING_KEY_FILE。"
    )
