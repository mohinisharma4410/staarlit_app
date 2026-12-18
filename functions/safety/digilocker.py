"""Phase 11: ID check with DigiLocker (MeriPehchaan OAuth 2.0 + PKCE).

Flow
  start_id_check (callable)   -> {url}: the app opens it in the browser
  person signs in to DigiLocker and allows Starlit to read their basic details
  digilocker_callback (HTTPS) -> swaps the code for the token response, reads
                                 the date of birth (and whether it comes from
                                 Aadhaar), checks 18+ and that it matches the
                                 profile age, then sets users/{uid}.idVerified
What we keep: idVerified + when, and the method. Not the name, DOB, Aadhaar
number or DigiLocker id (data minimisation, DPDP Act).

Needs a DigiLocker / API Setu partner account. Secrets:
  DIGILOCKER_CLIENT_ID, DIGILOCKER_CLIENT_SECRET
and the redirect URL registered with DigiLocker, e.g.
  https://asia-south1-<project>.cloudfunctions.net/digilocker_callback
Endpoint paths follow the MeriPehchaan requester spec; check them against the
version DigiLocker gives you when you register.
"""
from __future__ import annotations

import base64
import hashlib
import secrets
from datetime import date, datetime, timedelta
from typing import Callable, Optional
from urllib.parse import urlencode

from matching.feed import MatchingError

AUTHORIZE_URL = "https://digilocker.meripehchaan.gov.in/public/oauth2/1/authorize"
TOKEN_URL = "https://digilocker.meripehchaan.gov.in/public/oauth2/1/token"
STATE_TTL = timedelta(minutes=15)
AGE_TOLERANCE = 1  # profile ages refresh daily; allow a birthday in between


def _pkce() -> tuple[str, str]:
    verifier = secrets.token_urlsafe(64)[:96]
    challenge = base64.urlsafe_b64encode(hashlib.sha256(verifier.encode()).digest()).rstrip(b"=").decode()
    return verifier, challenge


def handle_start(store, uid: str, client_id: str, redirect_uri: str, now) -> dict:
    profile = store.get_profile(uid) or {}
    if profile.get("idVerified"):
        return {"status": "verified"}
    if not client_id:
        raise MatchingError("failed-precondition", "ID check isn't switched on yet.")
    state = secrets.token_urlsafe(24)
    verifier, challenge = _pkce()
    store.set_id_check(uid, {"state": state, "verifier": verifier, "startedAt": now, "status": "started"})
    query = urlencode({
        "response_type": "code",
        "client_id": client_id,
        "redirect_uri": redirect_uri,
        "state": f"{uid}.{state}",
        "code_challenge": challenge,
        "code_challenge_method": "S256",
        "scope": "openid",
    })
    return {"status": "started", "url": f"{AUTHORIZE_URL}?{query}"}


def parse_dob(raw) -> Optional[date]:
    """DigiLocker sends DDMMYYYY; accept a few other common shapes too."""
    if not isinstance(raw, str):
        return None
    raw = raw.strip()
    for fmt in ("%d%m%Y", "%d-%m-%Y", "%d/%m/%Y", "%Y-%m-%d"):
        try:
            return datetime.strptime(raw, fmt).date()
        except ValueError:
            continue
    return None


def age_on(dob: date, today: date) -> int:
    return today.year - dob.year - ((today.month, today.day) < (dob.month, dob.day))


def handle_callback(store, state_param: str, code: str, exchange: Callable[[str, str], dict], now) -> dict:
    """exchange(code, verifier) -> DigiLocker's token response (dict).
    Returns {"ok": bool, "message": str} for the page the person sees."""
    uid, _, state = (state_param or "").partition(".")
    check = store.get_id_check(uid) if uid else None
    if not check or check.get("status") != "started" or not secrets.compare_digest(check.get("state", ""), state):
        return {"ok": False, "message": "This link has expired. Start the ID check again in Starlit."}
    if now - check["startedAt"] > STATE_TTL:
        store.set_id_check(uid, {"status": "expired", "at": now})
        return {"ok": False, "message": "That took too long. Start the ID check again in Starlit."}
    if not code:
        store.set_id_check(uid, {"status": "cancelled", "at": now})
        return {"ok": False, "message": "No problem. You can verify your ID any time from Privacy & safety."}
    try:
        token = exchange(code, check["verifier"]) or {}
    except Exception:
        store.set_id_check(uid, {"status": "failed", "at": now, "reason": "exchange"})
        return {"ok": False, "message": "DigiLocker didn't respond. Please try again in a bit."}

    dob = parse_dob(token.get("dob"))
    profile = store.get_profile(uid) or {}
    today = now.date() if hasattr(now, "date") else now
    reason = None
    if dob is None:
        reason = "no_dob"
    elif age_on(dob, today) < 18:
        reason = "under_18"
    elif isinstance(profile.get("age"), int) and abs(age_on(dob, today) - profile["age"]) > AGE_TOLERANCE:
        reason = "age_mismatch"
    if reason:
        store.set_id_check(uid, {"status": "rejected", "at": now, "reason": reason})
        store.add_notice(uid, {"kind": "id_check", "at": now, "text": {
            "no_dob": "We couldn't read a date of birth from DigiLocker, so your ID isn't verified yet.",
            "under_18": "Starlit is for people 18 and over.",
            "age_mismatch": "The age on your ID doesn't match your profile. Fix your birth date, then try again.",
        }[reason]})
        return {"ok": False, "message": "We couldn't verify your ID. Open Starlit to see why."}

    store.set_id_check(uid, {"status": "verified", "at": now, "method": "digilocker",
                             "aadhaar": token.get("eaadhaar") == "Y"})
    store.set_id_verified(uid, now)
    store.add_notice(uid, {"kind": "id_check", "at": now,
                           "text": "Your ID is verified ✓ People now see the ID badge on your profile."})
    return {"ok": True, "message": "ID verified ✓ You can go back to Starlit."}


def make_exchange(client_id: str, client_secret: str, redirect_uri: str) -> Callable[[str, str], dict]:
    def exchange(code: str, verifier: str) -> dict:
        import requests

        r = requests.post(TOKEN_URL, data={
            "grant_type": "authorization_code",
            "code": code,
            "client_id": client_id,
            "client_secret": client_secret,
            "redirect_uri": redirect_uri,
            "code_verifier": verifier,
        }, timeout=20)
        r.raise_for_status()
        return r.json()

    return exchange
