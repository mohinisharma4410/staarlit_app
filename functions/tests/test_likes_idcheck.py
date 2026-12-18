"""Phase 11: Likes you, the like push, push settings, and the DigiLocker ID check."""
import sys
from datetime import date, datetime, timedelta, timezone
from pathlib import Path
from urllib.parse import parse_qs, urlparse

import pytest

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
sys.path.insert(0, str(Path(__file__).resolve().parent))

from fakes import FakeNotifier, InMemoryStore  # noqa: E402
from matching import MatchingError, handle_like_received, handle_likes_you, handle_swipe  # noqa: E402
from matching.chat import push_allowed  # noqa: E402
from safety import digilocker  # noqa: E402

NOW = datetime(2026, 12, 17, 12, 0, tzinfo=timezone.utc)


@pytest.fixture
def store():
    s = InMemoryStore()
    s.add_user("arjun", gender="man", wants=["women"], age=27, moon_longitude=113.59)
    s.add_user("meera", gender="woman", wants=["men"], age=26, moon_longitude=108.46, photos=["m.jpg"])
    s.add_user("sara", gender="woman", wants=["men"], age=27, moon_longitude=200.0)
    return s


# ---------------------------------------------------------------- likes you
def test_likes_you_is_locked_without_plus(store):
    handle_swipe(store, "meera", "arjun", "like")
    handle_swipe(store, "sara", "arjun", "like")
    out = handle_likes_you(store, "arjun")
    assert out["count"] == 2 and out["unlocked"] is False
    assert out["candidates"] == []
    assert len(out["teasers"]) == 2 and set(out["teasers"][0]) == {"percent", "emoji"}
    assert "meera" not in str(out) and "m.jpg" not in str(out)


def test_likes_you_with_plus_shows_cards_and_hides_answered(store):
    store.profiles["arjun"]["plus"] = True
    handle_swipe(store, "meera", "arjun", "like")
    handle_swipe(store, "sara", "arjun", "like")
    out = handle_likes_you(store, "arjun")
    assert out["unlocked"] and {c["uid"] for c in out["candidates"]} == {"meera", "sara"}
    handle_swipe(store, "arjun", "sara", "pass")
    assert [c["uid"] for c in handle_likes_you(store, "arjun")["candidates"]] == ["meera"]
    # Liking back from Likes you makes the match straight away.
    assert handle_swipe(store, "arjun", "meera", "like")["matched"] is True
    assert handle_likes_you(store, "arjun")["count"] == 0


def test_likes_you_skips_blocked_and_no_longer_eligible(store):
    store.profiles["arjun"]["plus"] = True
    handle_swipe(store, "meera", "arjun", "like")
    handle_swipe(store, "sara", "arjun", "like")
    store.blocks.setdefault("arjun", set()).add("meera")
    store.profiles["sara"]["ageMax"] = 25  # arjun no longer in her range
    assert handle_likes_you(store, "arjun")["count"] == 0


def test_passes_are_not_likes(store):
    handle_swipe(store, "meera", "arjun", "pass")
    assert handle_likes_you(store, "arjun")["count"] == 0


def test_likes_you_needs_a_finished_profile(store):
    store.profiles["arjun"]["onboardingComplete"] = False
    with pytest.raises(MatchingError):
        handle_likes_you(store, "arjun")


def test_like_push_is_anonymous_and_rate_limited(store):
    n = FakeNotifier()
    assert handle_like_received(store, n, "arjun", NOW) is True
    assert handle_like_received(store, n, "arjun", NOW + timedelta(hours=2)) is False
    assert handle_like_received(store, n, "arjun", NOW + timedelta(hours=13)) is True
    assert len(n.sent) == 2 and n.sent[0]["data"] == {"type": "likes"}
    assert "meera" not in str(n.sent).lower()


def test_push_settings():
    assert push_allowed(None, {"type": "message"})
    assert push_allowed({"likes": False}, {"type": "message"})
    assert not push_allowed({"likes": False}, {"type": "likes"})
    assert not push_allowed({"dates": False}, {"type": "dayOut"})
    assert push_allowed({"dates": "nope"}, {"type": "date"})
    assert push_allowed({}, {"type": "something_new"})


# --------------------------------------------------------------- DigiLocker
def start(store, uid="arjun"):
    out = digilocker.handle_start(store, uid, "client-1", "https://cb.example/cb", NOW)
    q = parse_qs(urlparse(out["url"]).query)
    return out, q


def test_start_builds_a_pkce_link(store):
    out, q = start(store)
    assert out["status"] == "started" and out["url"].startswith(digilocker.AUTHORIZE_URL)
    assert q["code_challenge_method"] == ["S256"] and q["client_id"] == ["client-1"]
    assert q["state"][0].startswith("arjun.")
    check = store.get_id_check("arjun")
    assert check["status"] == "started" and len(check["verifier"]) >= 43


def test_start_without_credentials_or_when_done(store):
    with pytest.raises(MatchingError):
        digilocker.handle_start(store, "arjun", "", "https://cb", NOW)
    store.profiles["arjun"]["idVerified"] = True
    assert digilocker.handle_start(store, "arjun", "c", "https://cb", NOW) == {"status": "verified"}


def test_callback_verifies_and_keeps_nothing_personal(store):
    _, q = start(store)
    seen = {}

    def exchange(code, verifier):
        seen.update(code=code, verifier=verifier)
        return {"dob": "15061999", "name": "Arjun Rao", "eaadhaar": "Y", "digilockerid": "abc"}

    out = digilocker.handle_callback(store, q["state"][0], "the-code", exchange, NOW)
    assert out["ok"] is True
    assert seen["verifier"] == store.id_checks["arjun"].get("verifier", seen["verifier"])
    assert store.profiles["arjun"]["idVerified"] is True
    kept = str(store.id_checks["arjun"]) + str(store.profiles["arjun"])
    for secret in ("15061999", "Arjun Rao", "abc"):
        assert secret not in kept


def test_callback_rejects_wrong_state_expired_and_cancelled(store):
    _, q = start(store)
    never = lambda c, v: pytest.fail("should not exchange")  # noqa: E731
    assert not digilocker.handle_callback(store, "arjun.wrong", "c", never, NOW)["ok"]
    assert not digilocker.handle_callback(store, "", "c", never, NOW)["ok"]
    assert not digilocker.handle_callback(store, q["state"][0], "c", never, NOW + timedelta(minutes=20))["ok"]
    _, q = start(store)
    out = digilocker.handle_callback(store, q["state"][0], "", never, NOW)
    assert not out["ok"] and store.id_checks["arjun"]["status"] == "cancelled"


def test_callback_age_checks(store):
    for dob, reason in (("01012012", "under_18"), ("01011980", "age_mismatch"), ("garbage", "no_dob")):
        _, q = start(store)
        out = digilocker.handle_callback(store, q["state"][0], "c", lambda c, v, d=dob: {"dob": d}, NOW)
        assert not out["ok"] and store.id_checks["arjun"]["reason"] == reason
    assert not store.profiles["arjun"].get("idVerified")


def test_callback_survives_a_failed_exchange(store):
    _, q = start(store)

    def boom(c, v):
        raise RuntimeError("down")

    assert not digilocker.handle_callback(store, q["state"][0], "c", boom, NOW)["ok"]


def test_parse_dob_and_age():
    assert digilocker.parse_dob("15061999") == date(1999, 6, 15)
    assert digilocker.parse_dob("1999-06-15") == date(1999, 6, 15)
    assert digilocker.parse_dob(None) is None
    assert digilocker.age_on(date(1999, 6, 15), date(2026, 6, 14)) == 26
    assert digilocker.age_on(date(1999, 6, 15), date(2026, 6, 15)) == 27
