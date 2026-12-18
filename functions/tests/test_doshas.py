"""Phase 11: Manglik with cancellations, Nadi/Bhakoot exceptions, birth-time
confidence, and the viewer's own filters."""
import sys
from pathlib import Path

import pytest

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
sys.path.insert(0, str(Path(__file__).resolve().parent))

from fakes import InMemoryStore  # noqa: E402
from kundli_engine import MoonProfile, bhakoot_check, manglik_status, mars_match, nadi_check  # noqa: E402
from kundli_engine.doshas import traditional_checks  # noqa: E402
from matching import handle_get_feed  # noqa: E402
from matching.feed import passes_filters  # noqa: E402


def moon(rashi, nakshatra, pada=1):
    return MoonProfile(rashi=rashi, nakshatra=nakshatra, pada=pada, degree_in_sign=1.0)


# ------------------------------------------------------------------- Manglik
def test_mars_in_dosha_house_without_cancellation():
    # Mars in Karka, Moon in Mesha: 4th house, Karka doesn't cancel the 4th.
    s = manglik_status({"rashi": 0, "marsRashi": 3, "birthTimeApprox": True})
    assert s == {"manglik": True, "cancelled": False, "reason": None, "approx": True}


def test_mars_in_own_sign_cancels():
    s = manglik_status({"rashi": 4, "marsRashi": 7, "birthTimeApprox": True})  # 4th house, in Vrishchika
    assert s["manglik"] and s["cancelled"] and s["reason"] == "mars_strong"


def test_house_sign_exception_cancels():
    s = manglik_status({"rashi": 1, "marsRashi": 2, "birthTimeApprox": True})  # 2nd house in Mithuna
    assert s["manglik"] and s["cancelled"] and s["reason"] == "house_sign"


def test_lagna_counts_only_with_a_known_birth_time():
    k = {"rashi": 0, "marsRashi": 2, "lagnaRashi": 2}  # 3rd from Moon (fine), 1st from Lagna (dosha)
    assert manglik_status({**k, "birthTimeApprox": False})["manglik"] is True
    assert manglik_status({**k, "birthTimeApprox": True})["manglik"] is False


def test_old_profiles_fall_back_to_the_stored_flag():
    assert manglik_status({"rashi": 0, "isManglik": True})["manglik"] is True


def test_mars_match_is_pair_level():
    yes = {"manglik": True, "cancelled": False}
    cancelled = {"manglik": True, "cancelled": True}
    no = {"manglik": False, "cancelled": False}
    assert mars_match(no, no) == "clear"
    assert mars_match(yes, yes) == "balanced"
    assert mars_match(yes, no) == "mismatch"
    assert mars_match(no, yes) == "mismatch"
    assert mars_match(cancelled, no) == "clear"


# ------------------------------------------------------------- Nadi, Bhakoot
def test_nadi_different_is_ok():
    assert nadi_check(moon(0, 0), moon(0, 1)) == "ok"  # Ashwini (Adi) vs Bharani (Madhya)


def test_nadi_same_sign_different_nakshatra_is_cancelled():
    assert nadi_check(moon(1, 2, 2), moon(1, 3, 1)) == "cancelled"  # Krittika & Rohini in Vrishabha, both Antya


def test_nadi_same_nakshatra_different_pada_is_cancelled():
    assert nadi_check(moon(0, 0, 1), moon(0, 0, 3)) == "cancelled"


def test_nadi_same_nakshatra_same_pada_is_a_dosha():
    assert nadi_check(moon(0, 0, 2), moon(0, 0, 2)) == "dosha"


def test_nadi_same_nadi_far_apart_is_a_dosha():
    assert nadi_check(moon(0, 0), moon(2, 5)) == "dosha"  # Ashwini vs Ardra, both Adi


def test_bhakoot():
    assert bhakoot_check(moon(0, 0), moon(1, 3)) == "dosha"         # 2/12, Mars vs Venus (neutral)
    assert bhakoot_check(moon(0, 0), moon(6, 14)) == "ok"           # 1/7 is good
    assert bhakoot_check(moon(0, 0), moon(5, 12)) == "dosha"        # 6/8, Mars vs Mercury (enemies)
    assert bhakoot_check(moon(0, 0), moon(7, 17)) == "cancelled"    # 6/8, both ruled by Mars
    assert bhakoot_check(moon(0, 0), moon(4, 9)) == "cancelled"     # 5/9, Mars & Sun are friends both ways
    assert bhakoot_check(moon(4, 9), moon(0, 0)) == "cancelled"     # symmetric


def test_checks_never_name_the_person_or_jargon_of_one_chart():
    c = traditional_checks(moon(0, 0), {"rashi": 0, "marsRashi": 3, "birthTimeApprox": False, "lagnaRashi": 5},
                           moon(6, 14), {"rashi": 6, "marsRashi": 6, "birthTimeApprox": True}, 25.5)
    assert set(c) == {"points", "mars", "nadi", "bhakoot", "confidence"}
    assert c["confidence"] == "approx"
    assert c["points"] == 25.5


# ------------------------------------------------------------- feed filters
@pytest.fixture
def store():
    s = InMemoryStore()
    s.add_user("arjun", gender="man", wants=["women"], age=27, moon_longitude=113.59)
    return s


def uids(store):
    return [c["uid"] for c in handle_get_feed(store, "arjun")["candidates"]]


def test_language_religion_diet_intent_filters(store):
    store.add_user("meera", gender="woman", wants=["men"], age=26, moon_longitude=108.46,
                   languages=["kannada", "english"], religion="hindu", intent="marriage",
                   foodPrefs={"diet": "veg"})
    store.add_user("sara", gender="woman", wants=["men"], age=27, moon_longitude=200.0,
                   languages=["english"], intent="dating", foodPrefs={"diet": "nonveg"})
    assert set(uids(store)) == {"meera", "sara"}
    store.profiles["arjun"]["filters"] = {"languages": ["kannada"]}
    assert uids(store) == ["meera"]
    store.profiles["arjun"]["filters"] = {"religions": ["hindu"]}
    assert uids(store) == ["meera"]  # blank religion doesn't show once the filter is on
    store.profiles["arjun"]["filters"] = {"diets": ["nonveg"]}
    assert uids(store) == ["sara"]
    store.profiles["arjun"]["filters"] = {"intents": ["marriage", "long_term"]}
    assert uids(store) == ["meera"]


def test_verified_only(store):
    store.add_user("meera", gender="woman", wants=["men"], age=26, moon_longitude=108.46, verified=True)
    store.add_user("riya", gender="woman", wants=["men"], age=26, moon_longitude=150.0, idVerified=True)
    store.add_user("sara", gender="woman", wants=["men"], age=27, moon_longitude=200.0)
    store.profiles["arjun"]["filters"] = {"verifiedOnly": True}
    assert set(uids(store)) == {"meera", "riya"}


def test_manglik_filter_hides_only_mismatches(store):
    store.kundlis["arjun"].update(marsRashi=(store.kundlis["arjun"]["rashi"] + 11) % 12, birthTimeApprox=True)  # 12th: Manglik
    store.add_user("meera", gender="woman", wants=["men"], age=26, moon_longitude=108.46)
    store.add_user("sara", gender="woman", wants=["men"], age=27, moon_longitude=200.0)
    store.kundlis["meera"].update(marsRashi=(store.kundlis["meera"]["rashi"] + 2) % 12, birthTimeApprox=True)  # 3rd: not
    store.kundlis["sara"].update(marsRashi=(store.kundlis["sara"]["rashi"] + 7) % 12, birthTimeApprox=True)    # 8th: Manglik
    # Make sure neither of the Manglik placements is cancelled by sign.
    from kundli_engine.doshas import manglik_status as ms
    assert not ms(store.kundlis["arjun"])["cancelled"] and not ms(store.kundlis["sara"])["cancelled"]
    cards = {c["uid"]: c for c in handle_get_feed(store, "arjun")["candidates"]}
    assert cards["meera"]["checks"]["mars"] == "mismatch"
    assert cards["sara"]["checks"]["mars"] == "balanced"
    store.profiles["arjun"]["filters"] = {"manglik": True}
    assert uids(store) == ["sara"]


def test_bad_filters_are_ignored():
    assert passes_filters({"filters": "nope"}, {}, None)
    assert passes_filters({"filters": {"languages": [1, 2]}}, {}, None)
