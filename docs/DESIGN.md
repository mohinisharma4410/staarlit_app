# Starlit design system: "Sugar Pastels", Pistachio & Silver balance

**The idea:** an Indian mithai box, used with restraint: a silver-white ground, pistachio for selection and quiet fills, charcoal for text and everyday buttons, raspberry saved for likes, hearts and the big "yes" moments, and barfi pink only as an accent (glows, heart tags). Star moments turn to a charcoal night. Fraunces is the voice, DM Sans does the work, and a four-point **sparkle** is the one motif.

## Colour (lib/app/theme/app_colors.dart)

| Token | Hex | Use |
|---|---|---|
| cream (silver-white) | #F7F7F4 | page background |
| paper | #FFFFFF | cards, sheets, floating nav |
| blush (pistachio mist) | #EEF4E6 | tags, selected nav pill, soft fills |
| sage / sageDeep / pistachioInk | #B5D99C / #7FB069 / #48723A | selected chips, my chat bubbles, ring, pistachio text |
| sageMist (silver mist) | #F0F0EC | quiet fills, tracks |
| silver / silverDeep | #E6E6E6 / #B9B9C2 | vark foil on the verified seal |
| pink / blushDeep / petal | #FCE5EB / #F7C6D0 / #EFA3B8 | heart tags, glows, decoration only |
| forest = ink (charcoal) | #26282B | primary buttons, body text (13.8:1) |
| inkMuted | #65686B | secondary text (5.2:1) |
| rose / raspberry | #B8466F / #C2577A | likes, hearts, unread |
| nightSky → nightSkyHigh | #1B1C1F → #3A3C42 | star moments only |

Gradients: `like` (#D9668F → #A8436A raspberry glaze, the big yes), `charcoal`, `vark` (silver foil), `ringSweep` (pistachio).

Shadows are berry-tinted (`AppColors.shadow()`), never grey.

## Type

Fraunces 600/700 for display, headline and title (tight negative tracking). DM Sans for body, labels and buttons. Eyebrows are DM Sans 700, 11 px, uppercase, 1.6 letter-spacing, rose, with a sparkle.

## Shape & spacing

- Cards are 28 px (feed 30), tiles 20, fields 18, and buttons and tags are pills.
- Page margin is 20; gaps are 4/8/12/16/24/32 (`Gap`).

## Building blocks (lib/shared/widgets/decor.dart)

| Widget | What it is |
|---|---|
| `StarlitBackdrop` | Shell with a pink glow top-left, a pistachio glow bottom-right and a few sparkles. Behind every main tab, login and onboarding |
| `ScreenHeader` + `Eyebrow` | Every tab's top: a sparkle eyebrow, a Fraunces title and a muted line |
| `SoftCard` | A raised paper card: hairline edge and a two-layer soft shadow |
| `PillTag` | Rounded tags for distance, vibe, shared interests and fit |
| `AuraPortrait` / `PersonAvatar` | People without photos get a unique gradient "aura" with their initial (same person, same aura). An optional rose→pistachio ring marks new matches |
| `StarEmblem` | The ring-and-sparkle mark (login, the stars card) |
| `Sparkle`, `SparkleField` | The motif |

## Components (lib/shared/widgets/ui_kit.dart)

| Widget | What it is |
|---|---|
| `Pressable` | Hover lift and press squeeze for anything tappable (tappable `SoftCard`s use it); off with reduce motion |
| `GradientButton` | Raspberry-glaze pill that glows on hover: Say hi and other big yes moments |
| `CircleAction` | Round floating actions on the feed card: pass, like (raspberry, larger), why |
| `PhotoSegments` | Story-style photo bars on cards with several photos |
| `TypingDots` | Bobbing dots while a match is typing (demo chat) |
| `GlassPanel` | Frosted white name plate (blur 14) laid over portraits |
| `VarkSeal` | Silver-foil verified seal with a raspberry tick (used by `VerifiedBadge`) |
| `SweepRingPainter` | Match ring with a pistachio sweep (used by `MatchRing`) |
| `FloatingNavBar` | Floating white pill nav with a blush selected pill and unread badges |

## Rules

- Night sky appears only for star moments. Everything else is daylight.
- Raspberry only for the yes moments (Like, Say hi) and hearts. Everyday buttons are charcoal.
- Demo photos live in assets/demo/ (Karan, Aditya, Asha, Ananya); everyone else shows an aura.
- Feed cards are swipe-deck cards: a tall full-bleed photo (tap the edges to step through photos), a frosted name plate with the ring, and pass / like / why buttons floating on the photo's edge. Filter chips (For you, Nearby, Verified, Top matches) sit above the feed.
- The match reveal shows both photos as tilted polaroids with the ring between them.
- Motion is purposeful and respects "reduce motion": the ring fills, cards slide off, the match reveal glides in.

## Logo: "Wish"

A shooting star whose trail draws a heart: a wish on a star that becomes a date.
The trail fades in from nothing to blush, and the star glows white with a pink halo, on a charcoal night tile.

- Master art: `assets/brand/logo.svg` (full-bleed icon) and its layers (`icon_background`, `icon_foreground`, `icon_monochrome`, `logo_mark`, `splash_android12`, `feature_graphic`). The PNGs are exported from these; see `tools/release/make_icon.py`.
- App icon and launch screen: `dart run flutter_launcher_icons` and `dart run flutter_native_splash:create`. Codemagic runs both.
- In the app: `StarlitLogo` (lib/shared/widgets/starlit_logo.dart) draws the same mark live. The trail draws itself in, then the star pops; hover or tap replays the glint. `tile: false` gives the mark alone for dark cards.
- Never pair the star with a crescent. It should read as neutral across communities.

## Motion and hover (lib/shared/widgets/motion.dart)

| Piece | Where |
|---|---|
| `GracefulPageTransitionsBuilder` | Page changes fade in and rise 3.5%, and the old page dims a touch. Android, web and desktop; iOS keeps its native slide and back-swipe. |
| `Entrance` | Lists and headers fade and lift in, staggered by index (capped at 8). Used in Chats, Likes you and the profile. |
| `Skeleton` | Shimmering placeholders while the deck loads. |
| `SparkleBurst` | Little sparkles fly out of the like button on every like. |
| `HoverTilt` | On web and desktop, the top card and Likes you tiles lean towards the mouse. |
| Theme | Pistachio hover on every list tile, icon and outlined button. Filled buttons lift on hover and settle on press. The tab bar shows a hover pill and bounces the selected icon. |

All of it switches off with the phone's reduce-motion setting.
