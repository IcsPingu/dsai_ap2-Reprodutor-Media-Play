"""Short-lived, signed playback tokens for Navidrome tracks.

The browser receives only an opaque token. It carries a random id, an expiry and
the local track id; it never carries a server URL, username, password or Subsonic
token. The same account and connection used to issue it are required to redeem it.
"""

import base64
import hashlib
import hmac
import json
import re
import secrets
import time

from core import navidrome_config as config
from core.i18n import N_
from core.subsonic_client import ALLOWED_HEADERS, MAX_STREAM_BYTES, StreamResult

TOKEN_SECONDS = 300
MAX_TOKEN_CHARS = 512
MAX_TRACK_ID = 240
TRACK_ID = re.compile(r"^[A-Za-z0-9][A-Za-z0-9:_-]*$")
SIGNATURE = re.compile(r"^[0-9a-f]{64}$")

MSG_INVALID_TOKEN = N_("Token de reprodução inválido.")
MSG_EXPIRED_TOKEN = N_("O token de reprodução expirou. Tente novamente.")
MSG_OTHER_ACCOUNT = N_("Esta faixa pertence a outra conta.")
MSG_BAD_AUDIO = N_("O servidor Navidrome não devolveu um áudio válido.")
MSG_TOO_LARGE = N_("A faixa excedeu o limite permitido para reprodução.")


class PlaybackError(ValueError):
    """Playback problem that is safe to show in the UI."""


class TokenError(PlaybackError):
    """The playback token cannot be redeemed."""


def _key():
    return hashlib.sha256(config.credential_material().encode("utf-8")).digest()


def _account_scope(identity):
    account = str(identity or "").strip()
    if not account:
        raise TokenError(MSG_OTHER_ACCOUNT)
    digest = hmac.new(_key(), f"account|{account}".encode("utf-8"), hashlib.sha256).hexdigest()
    return digest[:24]


def _scope(identity, connection):
    account = str(identity or "").strip()
    fingerprint = str(getattr(connection, "key_fingerprint", "") or "").strip()
    if not account or not fingerprint:
        raise TokenError(MSG_OTHER_ACCOUNT)
    digest = hmac.new(_key(), f"{account}|{fingerprint}".encode("utf-8"), hashlib.sha256).hexdigest()
    return digest[:24]


def _encode(raw):
    return base64.urlsafe_b64encode(raw).decode("ascii").rstrip("=")


def _decode(value):
    return base64.urlsafe_b64decode(value + "=" * (-len(value) % 4))


def issue(identity, track_id, connection, *, now=None):
    """Create a signed token bound to one account, connection and local track id."""
    track_id = str(track_id or "").strip()
    if not track_id or len(track_id) > MAX_TRACK_ID or not TRACK_ID.match(track_id):
        raise TokenError(MSG_INVALID_TOKEN)
    scope = _scope(identity, connection)
    issued = int(time.time() if now is None else now)
    payload = {
        "acc": _account_scope(identity),
        "exp": issued + TOKEN_SECONDS,
        "jti": secrets.token_hex(16),
        "scp": scope,
        "tid": track_id,
    }
    body = _encode(json.dumps(payload, sort_keys=True, separators=(",", ":")).encode("utf-8"))
    signature = hmac.new(_key(), body.encode("ascii"), hashlib.sha256).hexdigest()
    return f"{body}.{signature}"


def _payload(token, identity, now):
    if not isinstance(token, str) or not token or len(token) > MAX_TOKEN_CHARS or token.count(".") != 1:
        raise TokenError(MSG_INVALID_TOKEN)
    body, signature = token.split(".")
    if not body or not SIGNATURE.match(signature):
        raise TokenError(MSG_INVALID_TOKEN)
    expected = hmac.new(_key(), body.encode("ascii"), hashlib.sha256).hexdigest()
    if not hmac.compare_digest(expected, signature):
        raise TokenError(MSG_INVALID_TOKEN)
    try:
        payload = json.loads(_decode(body).decode("utf-8"))
    except (UnicodeError, ValueError, TypeError) as error:
        raise TokenError(MSG_INVALID_TOKEN) from error
    if not isinstance(payload, dict):
        raise TokenError(MSG_INVALID_TOKEN)
    expiry = payload.get("exp")
    if isinstance(expiry, bool) or not isinstance(expiry, int):
        raise TokenError(MSG_INVALID_TOKEN)
    if expiry < int(time.time() if now is None else now):
        raise TokenError(MSG_EXPIRED_TOKEN)
    account_scope = payload.get("acc")
    if not isinstance(account_scope, str) or not hmac.compare_digest(account_scope, _account_scope(identity)):
        raise TokenError(MSG_OTHER_ACCOUNT)
    return payload


def verify_identity(token, identity, *, now=None):
    """Check signature, expiry and account before the account's connection is loaded."""
    payload = _payload(token, identity, now)
    return _track_id(payload)


def _track_id(payload):
    track_id = payload.get("tid")
    if not isinstance(track_id, str) or len(track_id) > MAX_TRACK_ID or not TRACK_ID.match(track_id):
        raise TokenError(MSG_INVALID_TOKEN)
    return track_id


def verify(token, identity, connection, *, now=None):
    """Return the local track id only for an intact, fresh and correctly scoped token."""
    payload = _payload(token, identity, now)
    scope = payload.get("scp")
    if not isinstance(scope, str) or not hmac.compare_digest(scope, _scope(identity, connection)):
        raise TokenError(MSG_OTHER_ACCOUNT)
    return _track_id(payload)


def validate_audio(result, max_bytes=MAX_STREAM_BYTES):
    """Return a small public view of a bounded audio response."""
    if not isinstance(result, StreamResult):
        raise PlaybackError(MSG_BAD_AUDIO)
    limit = int(max_bytes)
    if limit <= 0 or limit > MAX_STREAM_BYTES:
        raise PlaybackError(MSG_TOO_LARGE)
    content_type = str(result.content_type or "").split(";", 1)[0].strip().lower()
    if not (content_type.startswith("audio/") or content_type == "application/octet-stream"):
        raise PlaybackError(MSG_BAD_AUDIO)
    if len(result.body) > limit:
        raise PlaybackError(MSG_TOO_LARGE)
    headers = {
        name: str(value) for name, value in result.headers.items()
        if str(name).lower() in ALLOWED_HEADERS
    }
    return {
        "body": result.body,
        "content_type": content_type,
        "headers": headers,
        "status": result.status,
    }
