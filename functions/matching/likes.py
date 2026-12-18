"""Phase 11: "Likes you" and the push that tells people about it.

  likes/{uid}/from/{otherUid}   {percent, at}  written with every like (server only)

get_likes_you  -> people who liked me and I haven't answered yet, still a fit.
                  Starlit Plus (users/{uid}.plus, server-set) sees the cards;
                  everyone else gets the count and the match % only, so a
                  locked list can't be read from the network response.
on_like_received -> "Someone likes you" push, at most one per LIKE_PUSH_EVERY,
                  never naming the person.
"""
from __future__ import annotations

from datetime import timedelta

from .feed import (
    MatchingError,
    _card,
    is_ready,
    mutually_eligible,
    score,
    shared_interests,
)

LIKES_LIMIT = 50
LIKE_PUSH_EVERY = timedelta(hours=12)


def handle_likes_you(store, uid: str) -> dict:
    me = store.get_profile(uid)
    if not is_ready(me):
        raise MatchingError("failed-precondition", "Finish your profile first.")
    me_k = store.get_kundli(uid)
    skip = store.swiped_ids(uid) | store.blocked_ids(uid) | {uid}
    rows = [(u, d) for u, d in store.likes_received(uid) if u not in skip]
    kundlis = store.get_kundlis([u for u, _ in rows])
    cards = []
    for u, like in rows:
        other = store.get_profile(u)
        other_k = kundlis.get(u)
        if not is_ready(other) or not other_k or not me_k:
            continue
        if uid in store.blocked_ids(u):  # blocks are written both ways; belt and braces
            continue
        ok, distance = mutually_eligible(me, other)
        if not ok:
            continue
        vibe = score(me, me_k, other, other_k)
        card = _card(u, other, vibe, distance, shared_interests(me, other))
        card["likedAt"] = like.get("at")
        cards.append(card)
    cards.sort(key=lambda c: (-c["percent"], c["distanceKm"], c["uid"]))
    cards = cards[:LIKES_LIMIT]
    plus = bool(me.get("plus"))
    for c in cards:  # timestamps don't travel well through callables
        c.pop("likedAt", None)
    if plus:
        return {"count": len(cards), "unlocked": True, "candidates": cards, "teasers": []}
    return {"count": len(cards), "unlocked": False, "candidates": [],
            "teasers": [{"percent": c["percent"], "emoji": c["emoji"]} for c in cards]}


def handle_like_received(store, notifier, uid: str, now) -> bool:
    """Push "Someone likes you" unless one went out recently. True if sent."""
    last = store.get_like_push_at(uid)
    if last is not None and now - last < LIKE_PUSH_EVERY:
        return False
    store.set_like_push_at(uid, now)
    notifier.send(uid, "Someone likes you ✨", "See who's waiting in Likes you.", {"type": "likes"})
    return True
