"""Traditional checks on top of the 36 gunas.

* Mangal (Manglik) dosha: Mars in the 1st, 2nd, 4th, 7th, 8th or 12th house,
  counted from the Moon sign and, when the birth time is known, from the
  Lagna. Classic cancellations: Mars in its own sign (Mesha, Vrishchika) or
  exalted (Makara), or every dosha-causing placement falling in the sign that
  cancels it for that house (1st in Mesha, 2nd in Mithuna/Kanya, 4th in
  Mesha/Vrishchika, 7th in Karka/Makara, 8th in Dhanu/Meena, 12th in
  Vrishabha/Tula). Two Manglik people cancel each other out.
* Nadi dosha (same Nadi) is cancelled when both share the Moon sign but not
  the nakshatra, share the nakshatra but not the Moon sign, or share the
  nakshatra but not the pada.
* Bhakoot dosha (Moon signs 2/12, 5/9 or 6/8 apart) is cancelled when both
  Moon signs have the same lord or the lords are natural friends both ways.

Texts differ on these lists; this is the widely used set, kept in one place.
The match % itself stays the plain Ashtakoota score. These checks are shown
beside it, and Manglik can be used as a filter.
"""
from __future__ import annotations

from . import tables as t
from .ashtakoota import MoonProfile, _count

MANGLIK_HOUSES = (1, 2, 4, 7, 8, 12)
OWN_OR_EXALTED = frozenset({0, 7, 9})  # Mesha, Vrishchika (own), Makara (exalted)
HOUSE_SIGN_CANCEL = {1: {0}, 2: {2, 5}, 4: {0, 7}, 7: {3, 9}, 8: {8, 11}, 12: {1, 6}}


def mars_house(mars_rashi: int, ref_rashi: int) -> int:
    return (mars_rashi - ref_rashi) % 12 + 1


def manglik_status(kundli: dict) -> dict:
    """One person's Mangal dosha from their stored kundli doc (server only)."""
    approx = bool(kundli.get("birthTimeApprox"))
    mars = kundli.get("marsRashi")
    if mars is None:  # very old profile: only the stored flag
        flag = bool(kundli.get("isManglik"))
        return {"manglik": flag, "cancelled": False, "reason": None, "approx": approx}
    mars = int(mars)
    refs = [int(kundli["rashi"])] + ([] if approx or kundli.get("lagnaRashi") is None else [int(kundli["lagnaRashi"])])
    houses = [mars_house(mars, r) for r in refs]
    dosha = [h for h in houses if h in MANGLIK_HOUSES]
    if not dosha:
        return {"manglik": False, "cancelled": False, "reason": None, "approx": approx}
    if mars in OWN_OR_EXALTED:
        reason = "mars_strong"
    elif all(mars in HOUSE_SIGN_CANCEL[h] for h in dosha):
        reason = "house_sign"
    else:
        reason = None
    return {"manglik": True, "cancelled": reason is not None, "reason": reason, "approx": approx}


def effective_manglik(status: dict) -> bool:
    return bool(status["manglik"]) and not status["cancelled"]


def mars_match(a: dict, b: dict) -> str:
    """Pair-level only (never says who is Manglik):
    "clear"    neither has an active dosha
    "balanced" both do, so it cancels out
    "mismatch" only one does
    """
    ea, eb = effective_manglik(a), effective_manglik(b)
    if ea and eb:
        return "balanced"
    if ea or eb:
        return "mismatch"
    return "clear"


def nadi_check(a: MoonProfile, b: MoonProfile) -> str:
    """"ok", "cancelled" (same Nadi, but an exception applies) or "dosha"."""
    if t.NADI_BY_NAKSHATRA[a.nakshatra] != t.NADI_BY_NAKSHATRA[b.nakshatra]:
        return "ok"
    if a.rashi == b.rashi and a.nakshatra != b.nakshatra:
        return "cancelled"
    if a.nakshatra == b.nakshatra and (a.rashi != b.rashi or a.pada != b.pada):
        return "cancelled"
    return "dosha"


def bhakoot_check(a: MoonProfile, b: MoonProfile) -> str:
    """Symmetric: 2/12, 5/9 and 6/8 are bad either way round."""
    if _count(a.rashi, b.rashi, 12) not in t.BHAKOOT_BAD:
        return "ok"
    la, lb = t.RASHI_LORD[a.rashi], t.RASHI_LORD[b.rashi]
    if la == lb or (t.FRIENDSHIP[la][lb] == t.F and t.FRIENDSHIP[lb][la] == t.F):
        return "cancelled"
    return "dosha"


def _unsure(kundli: dict) -> bool:
    return bool(kundli.get("birthTimeApprox")) and kundli.get("moonStable") is not True


def traditional_checks(a_moon: MoonProfile, a_kundli: dict, b_moon: MoonProfile, b_kundli: dict,
                       gunas: float) -> dict:
    """What a card carries about the pair. No one's own chart details."""
    ma, mb = manglik_status(a_kundli), manglik_status(b_kundli)
    return {
        "points": round(gunas, 1),  # out of 36, pair-level
        "mars": mars_match(ma, mb),
        "nadi": nadi_check(a_moon, b_moon),
        "bhakoot": bhakoot_check(a_moon, b_moon),
        # Unknown birth time: noon is used. Only "approx" when the Moon changed
        # nakshatra or sign that day, so the score itself could be off.
        "confidence": "approx" if (_unsure(a_kundli) or _unsure(b_kundli)) else "high",
    }
