# Phase 11: traditional checks, swipe deck, Likes you, filters, richer profiles, ID check

## What's new

| Feature | App | Server |
|---|---|---|
| **Manglik + dosha exceptions** | "Traditional checks" in the profile sheet: Mars energy, long-term harmony (Nadi), emotional bond (Bhakoot). Plain words by default; Edit profile → *Show kundli terms* shows Manglik / Nadi / Bhakoot / Gun Milan points. "Mars differs" chip on cards. | `kundli_engine/doshas.py`: Mangal dosha from Moon (+ Lagna when the time is known) with own-sign / exalted / house-sign cancellations; both Manglik cancels out. Nadi and Bhakoot exceptions. Cards carry pair-level `checks` only (never whose chart has what). The match % is still the plain 36-point score. |
| **Unknown birth time** | Clearer onboarding text. "≈ Approximate" chip only when it actually matters. | For an unknown time the engine checks whether the Moon changed sign or nakshatra during that day (`moonStable`). If it didn't, the score is exact and no label shows. |
| **Filters** | Filters sheet (header button): age, distance, looking for, languages, religion, diet, verified only, Manglik-compatible only. | `passes_filters` in `matching/feed.py`, one-way (the viewer's choice). People who left a field blank don't show once that filter is on. |
| **Swipe deck** | Drag right to like, left to pass, LIKE / NOPE stamps follow the finger, next card grows into place. Buttons fling the card. Tap the card or ✦ for the full profile. Reduced motion: no flying. | — |
| **Richer profiles** | Edit profile → *Prompts & about me*: up to 3 prompts (12 questions), languages, religion (optional), what you're looking for. New photos are framed 4:5 before upload (pure Flutter, no native cropper). Tap a photo → *Make main photo*. | Cards include prompts, languages, intent, religion (if set). Rules validate the new fields. |
| **Likes you** | Heart button in the header with a count. Without Plus: blurred tiles with match % and an upsell. With Plus: the people; like back = instant match. Demo: Plus unlocks for free. | `get_likes_you`: Plus sees cards; everyone else gets only count + %, so a locked list can't be read from the network. `likes/{uid}/from/{other}` written with every like. |
| **Push** | Privacy & safety → *Notifications*: switch off matches, messages, dates or likes. | `on_like_received`: "Someone likes you" (no name), at most once every 12 h. `FcmNotifier` checks the settings before every push. |
| **ID check** | Privacy & safety → *Verify your ID with DigiLocker*, with what we read and keep. ID badge on cards. | `start_id_check` (OAuth 2.0 + PKCE link) and `digilocker_callback` (HTTPS). Checks 18+ and that the DOB matches the profile age. Keeps only `idVerified`, never name, DOB, Aadhaar or documents. |

Photo moderation (Cloud Vision SafeSearch on every upload) was already in place from Phase 9.

## Not done

- **Voice note intro.** It needs microphone permissions in the Android and iOS projects, which aren't in this repo (Codemagic generates `ios/`), plus audio moderation. It's the next small add.
- **Paying for Plus.** `users/{uid}.plus` is server-only. Set it by hand in the console until Razorpay or in-app purchase is wired up. In the app, "See who likes you" says it's coming soon.

## To switch on

1. `firebase deploy --only functions,firestore:rules`
2. DigiLocker: register as a requester on the DigiLocker / API Setu partner portal. Set the redirect URL to
   `https://asia-south1-<project>.cloudfunctions.net/digilocker_callback`, then
   `firebase functions:secrets:set DIGILOCKER_CLIENT_ID` and `DIGILOCKER_CLIENT_SECRET`.
   Check the token endpoint path against the spec version they give you (`safety/digilocker.py`).
3. Existing users get `moonStable` the next time their kundli is computed. Until then, an unknown time shows "approximate", as before.

## Tests

- Python: 268 functions tests (new: `test_doshas.py`, `test_likes_idcheck.py`, unknown-time cases).
- Rules: Phase 11 block in `tests/rules/firestore.rules.test.mjs` (needs the emulator).
- Dart: `test/kundli/doshas_test.dart` (same cases as Python), `test/matches/phase11_test.dart`. Not run here: run `flutter test`.
