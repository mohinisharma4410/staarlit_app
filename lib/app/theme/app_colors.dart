import 'package:flutter/material.dart';

/// Starlit palette: "Sugar Pastels", balanced (v2: "Pistachio & Silver").
///
/// Same box of Indian sweets, less pink: silver-white ground, pistachio for
/// selection and quiet fills, charcoal for text and everyday buttons, and the
/// raspberry glaze saved for likes, hearts and the big "yes" moments. Barfi
/// pink is an accent only (glows, sparkles). Token names are kept from the
/// first palette so every screen follows: `blush` is now the pistachio fill,
/// `forest` the charcoal primary, `rose` the raspberry.
abstract final class AppColors {
  // Brand palette
  static const blush = Color(0xFFEEF4E6); // pistachio mist: tags, nav pill, soft fills
  static const cream = Color(0xFFF7F7F4); // silver-white: app background
  static const sage = Color(0xFFB5D99C); // pistachio: selected chips, rings
  static const sageDeep = Color(0xFF7FB069); // deeper pistachio: icons, ring sweep
  static const pistachioInk = Color(0xFF48723A); // pistachio text (4.8:1 on mist)

  // Derived for depth
  static const paper = Color(0xFFFFFFFF); // raised cards
  static const blushDeep = Color(0xFFF7C6D0); // barfi pink: the accent (glows, highlights)
  static const pink = Color(0xFFFCE5EB); // soft pink: heart tags only
  static const sageMist = Color(0xFFF0F0EC); // silver mist: quiet fills, tracks
  static const petal = Color(0xFFEFA3B8); // decorative pink, never for text
  static const silver = Color(0xFFE6E6E6); // vark: neutral chips, hairlines
  static const silverDeep = Color(0xFFB9B9C2);

  // Readable text and actions
  static const forest = Color(0xFF26282B); // charcoal: primary buttons (white 14.8:1)
  static const ink = Color(0xFF26282B); // body text (13.8:1 on silver-white)
  static const inkMuted = Color(0xFF65686B); // secondary text (5.2:1)
  static const rose = Color(0xFFB8466F); // likes, hearts, unread (5.1:1 on white)
  static const raspberry = Color(0xFFC2577A); // brand raspberry (large text, fills)
  static const line = Color(0xFFE7E7E2); // hairlines

  // Star moments: a silver night with pink and pistachio starlight
  static const nightSky = Color(0xFF1B1C1F);
  static const nightSkyHigh = Color(0xFF3A3C42);

  // Dark mode
  static const night = Color(0xFF121314);
  static const nightSurface = Color(0xFF1B1C1E);
  static const nightCard = Color(0xFF242528);
  static const mist = Color(0xFFEDEDEA); // text on night

  /// Shadows tinted with charcoal-green, never flat grey.
  static Color shadow([double a = 0.08]) => const Color(0xFF1F2A1C).withValues(alpha: a);

  static const dusk = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [paper, cream, blush],
    stops: [0, 0.55, 1],
  );

  static const sky = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [nightSkyHigh, nightSky],
  );

  /// Likes and the big "yes" moments: a raspberry glaze.
  static const like = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFD9668F), Color(0xFFA8436A)],
  );

  /// Everyday primary buttons: charcoal with a soft sheen.
  static const charcoal = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF3A3D41), forest],
  );

  /// Silver vark: the foil on mithai. For badges and premium touches.
  static const vark = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFFFFFF), Color(0xFFE6E6E6), Color(0xFFC9C9D1), Color(0xFFF4F4F6)],
    stops: [0, 0.35, 0.65, 1],
  );

  /// The match ring: pistachio deepening, with a touch of pink at the start.
  static const ringSweep = SweepGradient(
    colors: [blushDeep, sage, sageDeep, pistachioInk, blushDeep],
    stops: [0, 0.25, 0.6, 0.92, 1],
  );
}

/// Spacing and shape scale, so screens line up.
abstract final class Gap {
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 12.0;
  static const lg = 16.0;
  static const xl = 24.0;
  static const xxl = 32.0;
  static const page = 20.0; // horizontal page margin
}

abstract final class Radii {
  static const card = 28.0;
  static const tile = 20.0;
  static const field = 18.0;
  static const chip = 999.0;
}
