// Profile models. Hand-written (no code generation) so there is nothing to build.
//
// Firestore layout:
//   users/{uid}                  UserProfile (readable by signed-in users)
//   users/{uid}/private/birth    BirthDetails (owner only)
//   users/{uid}/private/stars    StarsSummary (owner read, server write)
//   users/{uid}/private/kundli   server only

List<String> _strings(Object? v) => v is List<Object?> ? v.whereType<String>().toList() : const [];

/// A searchable place: birth place or current city.
class Place {
  const Place({
    required this.name,
    required this.region,
    required this.countryCode,
    required this.lat,
    required this.lon,
    required this.tz,
  });

  final String name;
  final String region; // state for India, country name elsewhere
  final String countryCode;
  final double lat;
  final double lon;
  final String tz;

  String get label => '$name, $region';

  Map<String, dynamic> toMap() => {
        'name': name,
        'region': region,
        'countryCode': countryCode,
        'lat': lat,
        'lon': lon,
        'tz': tz,
      };

  static Place? fromMap(Object? raw) {
    if (raw is! Map<Object?, Object?>) return null;
    final m = Map<String, dynamic>.from(raw);
    return Place(
      name: m['name'] as String? ?? '',
      region: m['region'] as String? ?? '',
      countryCode: m['countryCode'] as String? ?? '',
      lat: (m['lat'] as num?)?.toDouble() ?? 0,
      lon: (m['lon'] as num?)?.toDouble() ?? 0,
      tz: m['tz'] as String? ?? 'Asia/Kolkata',
    );
  }

  @override
  bool operator ==(Object other) =>
      other is Place && other.name == name && other.region == region && other.lat == lat && other.lon == lon;

  @override
  int get hashCode => Object.hash(name, region, lat, lon);
}

class FoodPrefs {
  const FoodPrefs({
    this.diet,
    this.cuisines = const [],
    this.drink,
    this.sweetTooth,
    this.allergies = const [],
  });

  final String? diet;
  final List<String> cuisines;
  final String? drink;
  final String? sweetTooth;
  final List<String> allergies;

  FoodPrefs copyWith({
    String? diet,
    List<String>? cuisines,
    String? drink,
    String? sweetTooth,
    List<String>? allergies,
  }) =>
      FoodPrefs(
        diet: diet ?? this.diet,
        cuisines: cuisines ?? this.cuisines,
        drink: drink ?? this.drink,
        sweetTooth: sweetTooth ?? this.sweetTooth,
        allergies: allergies ?? this.allergies,
      );

  Map<String, dynamic> toMap() => {
        if (diet != null) 'diet': diet,
        'cuisines': cuisines,
        if (drink != null) 'drink': drink,
        if (sweetTooth != null) 'sweetTooth': sweetTooth,
        'allergies': allergies,
      };

  static FoodPrefs fromMap(Object? raw) {
    if (raw is! Map<Object?, Object?>) return const FoodPrefs();
    final m = Map<String, dynamic>.from(raw);
    return FoodPrefs(
      diet: m['diet'] as String?,
      cuisines: _strings(m['cuisines']),
      drink: m['drink'] as String?,
      sweetTooth: m['sweetTooth'] as String?,
      allergies: _strings(m['allergies']),
    );
  }
}

class DatePrefs {
  const DatePrefs({this.budget, this.vibes = const [], this.times = const []});

  final String? budget;
  final List<String> vibes;
  final List<String> times;

  DatePrefs copyWith({String? budget, List<String>? vibes, List<String>? times}) => DatePrefs(
        budget: budget ?? this.budget,
        vibes: vibes ?? this.vibes,
        times: times ?? this.times,
      );

  Map<String, dynamic> toMap() => {
        if (budget != null) 'budget': budget,
        'vibes': vibes,
        'times': times,
      };

  static DatePrefs fromMap(Object? raw) {
    if (raw is! Map<Object?, Object?>) return const DatePrefs();
    final m = Map<String, dynamic>.from(raw);
    return DatePrefs(
      budget: m['budget'] as String?,
      vibes: _strings(m['vibes']),
      times: _strings(m['times']),
    );
  }
}

class LittleThings {
  const LittleThings({this.flowers = const [], this.chocolates = const [], this.hobbies = const []});

  final List<String> flowers;
  final List<String> chocolates;
  final List<String> hobbies;

  LittleThings copyWith({List<String>? flowers, List<String>? chocolates, List<String>? hobbies}) =>
      LittleThings(
        flowers: flowers ?? this.flowers,
        chocolates: chocolates ?? this.chocolates,
        hobbies: hobbies ?? this.hobbies,
      );

  Map<String, dynamic> toMap() => {'flowers': flowers, 'chocolates': chocolates, 'hobbies': hobbies};

  static LittleThings fromMap(Object? raw) {
    if (raw is! Map<Object?, Object?>) return const LittleThings();
    final m = Map<String, dynamic>.from(raw);
    return LittleThings(
      flowers: _strings(m['flowers']),
      chocolates: _strings(m['chocolates']),
      hobbies: _strings(m['hobbies']),
    );
  }
}

String? _nonEmpty(Object? v) => v is String && v.isNotEmpty ? v : null;

/// A Hinge-style prompt and the person's answer (Phase 11).
class ProfilePrompt {
  const ProfilePrompt(this.question, this.answer);
  final String question;
  final String answer;

  Map<String, String> toMap() => {'q': question, 'a': answer};

  static List<ProfilePrompt> listFrom(Object? raw) => [
        if (raw is List<Object?>)
          for (final p in raw)
            if (p is Map<Object?, Object?> && p['q'] is String && p['a'] is String)
              ProfilePrompt(p['q']! as String, p['a']! as String),
      ];
}

/// Who the person wants to see (Phase 11). Empty lists mean "anyone".
/// Applied by the server when building the feed.
class DiscoveryFilters {
  const DiscoveryFilters({
    this.languages = const [],
    this.religions = const [],
    this.diets = const [],
    this.intents = const [],
    this.verifiedOnly = false,
    this.manglik = false,
  });

  final List<String> languages;
  final List<String> religions;
  final List<String> diets;
  final List<String> intents;
  final bool verifiedOnly;

  /// Only Manglik-compatible matches.
  final bool manglik;

  int get activeCount =>
      [languages, religions, diets, intents].where((l) => l.isNotEmpty).length + (verifiedOnly ? 1 : 0) + (manglik ? 1 : 0);

  DiscoveryFilters copyWith({
    List<String>? languages,
    List<String>? religions,
    List<String>? diets,
    List<String>? intents,
    bool? verifiedOnly,
    bool? manglik,
  }) =>
      DiscoveryFilters(
        languages: languages ?? this.languages,
        religions: religions ?? this.religions,
        diets: diets ?? this.diets,
        intents: intents ?? this.intents,
        verifiedOnly: verifiedOnly ?? this.verifiedOnly,
        manglik: manglik ?? this.manglik,
      );

  Map<String, dynamic> toMap() => {
        'languages': languages,
        'religions': religions,
        'diets': diets,
        'intents': intents,
        'verifiedOnly': verifiedOnly,
        'manglik': manglik,
      };

  static DiscoveryFilters fromMap(Object? raw) {
    if (raw is! Map<Object?, Object?>) return const DiscoveryFilters();
    final m = Map<String, dynamic>.from(raw);
    return DiscoveryFilters(
      languages: _strings(m['languages']),
      religions: _strings(m['religions']),
      diets: _strings(m['diets']),
      intents: _strings(m['intents']),
      verifiedOnly: m['verifiedOnly'] == true,
      manglik: m['manglik'] == true,
    );
  }
}

/// Public profile: users/{uid}.
class UserProfile {
  const UserProfile({
    required this.uid,
    this.name = '',
    this.gender,
    this.interestedIn = const [],
    this.bio = '',
    this.photos = const [],
    this.age,
    this.food = const FoodPrefs(),
    this.date = const DatePrefs(),
    this.littleThings = const LittleThings(),
    this.city,
    this.maxDistanceKm = 25,
    this.ageMin = 21,
    this.ageMax = 35,
    this.onboardingStep = 0,
    this.onboardingComplete = false,
    this.kundliReady = false,
    this.verified = false,
    this.suspended = false,
    this.prompts = const [],
    this.languages = const [],
    this.religion,
    this.intent,
    this.filters = const DiscoveryFilters(),
    this.showTraditional = false,
    this.showActive = true,
    this.idVerified = false,
    this.plus = false,
  });

  final String uid;
  final String name;
  final String? gender; // man | woman | nonbinary
  final List<String> interestedIn; // men | women | everyone
  final String bio;
  final List<String> photos; // download URLs, first one is the main photo
  final int? age;
  final FoodPrefs food;
  final DatePrefs date;
  final LittleThings littleThings;
  final Place? city;
  final int maxDistanceKm;
  final int ageMin;
  final int ageMax;
  final int onboardingStep;
  final bool onboardingComplete;

  /// Set by the calc_kundli Cloud Function only (rules block clients).
  final bool kundliReady;

  /// Server-owned (Phase 9): passed the selfie check / paused for a safety review.
  final bool verified;
  final bool suspended;

  // Phase 11
  final List<ProfilePrompt> prompts;
  final List<String> languages;
  final String? religion; // optional; null = prefer not to say
  final String? intent; // marriage | long_term | dating | figuring_out
  final DiscoveryFilters filters;

  /// Show kundli terms (Manglik, Nadi, points out of 36) instead of plain words.
  final bool showTraditional;

  /// Share "Active now" (Phase 12). Off also hides everyone else's, like
  /// "last seen" in messaging apps.
  final bool showActive;

  /// Server-owned: passed the DigiLocker ID check / has Starlit Plus.
  final bool idVerified;
  final bool plus;

  UserProfile copyWith({
    String? name,
    String? gender,
    List<String>? interestedIn,
    String? bio,
    List<String>? photos,
    int? age,
    FoodPrefs? food,
    DatePrefs? date,
    LittleThings? littleThings,
    Place? city,
    int? maxDistanceKm,
    int? ageMin,
    int? ageMax,
    int? onboardingStep,
    bool? onboardingComplete,
    List<ProfilePrompt>? prompts,
    List<String>? languages,
    String? religion,
    bool clearReligion = false,
    String? intent,
    DiscoveryFilters? filters,
    bool? showTraditional,
    bool? showActive,
  }) =>
      UserProfile(
        uid: uid,
        name: name ?? this.name,
        gender: gender ?? this.gender,
        interestedIn: interestedIn ?? this.interestedIn,
        bio: bio ?? this.bio,
        photos: photos ?? this.photos,
        age: age ?? this.age,
        food: food ?? this.food,
        date: date ?? this.date,
        littleThings: littleThings ?? this.littleThings,
        city: city ?? this.city,
        maxDistanceKm: maxDistanceKm ?? this.maxDistanceKm,
        ageMin: ageMin ?? this.ageMin,
        ageMax: ageMax ?? this.ageMax,
        onboardingStep: onboardingStep ?? this.onboardingStep,
        onboardingComplete: onboardingComplete ?? this.onboardingComplete,
        kundliReady: kundliReady,
        verified: verified,
        suspended: suspended,
        prompts: prompts ?? this.prompts,
        languages: languages ?? this.languages,
        religion: clearReligion ? null : (religion ?? this.religion),
        intent: intent ?? this.intent,
        filters: filters ?? this.filters,
        showTraditional: showTraditional ?? this.showTraditional,
        showActive: showActive ?? this.showActive,
        idVerified: idVerified,
        plus: plus,
      );

  /// What the client writes. `kundliReady`, `verified` and `suspended` are deliberately absent (server-owned).
  Map<String, dynamic> toMap() => {
        'name': name,
        if (gender != null) 'gender': gender,
        'interestedIn': interestedIn,
        'bio': bio,
        'photos': photos,
        if (age != null) 'age': age,
        'foodPrefs': food.toMap(),
        'datePrefs': date.toMap(),
        'littleThings': littleThings.toMap(),
        if (city != null) 'city': city!.toMap(),
        'maxDistanceKm': maxDistanceKm,
        'ageMin': ageMin,
        'ageMax': ageMax,
        'onboardingStep': onboardingStep,
        'onboardingComplete': onboardingComplete,
        'prompts': [for (final p in prompts) p.toMap()],
        'languages': languages,
        'religion': religion ?? '', // '' = prefer not to say (merge writes can't drop a field)
        'intent': intent ?? '',
        'filters': filters.toMap(),
        'showTraditional': showTraditional,
        'showActive': showActive,
      };

  static UserProfile fromMap(String uid, Map<String, dynamic> m) => UserProfile(
        uid: uid,
        name: m['name'] as String? ?? '',
        gender: m['gender'] as String?,
        interestedIn: _strings(m['interestedIn']),
        bio: m['bio'] as String? ?? '',
        photos: _strings(m['photos']),
        age: (m['age'] as num?)?.toInt(),
        food: FoodPrefs.fromMap(m['foodPrefs']),
        date: DatePrefs.fromMap(m['datePrefs']),
        littleThings: LittleThings.fromMap(m['littleThings']),
        city: Place.fromMap(m['city']),
        maxDistanceKm: (m['maxDistanceKm'] as num?)?.toInt() ?? 25,
        ageMin: (m['ageMin'] as num?)?.toInt() ?? 21,
        ageMax: (m['ageMax'] as num?)?.toInt() ?? 35,
        onboardingStep: (m['onboardingStep'] as num?)?.toInt() ?? 0,
        onboardingComplete: m['onboardingComplete'] as bool? ?? false,
        kundliReady: m['kundliReady'] as bool? ?? false,
        verified: m['verified'] == true,
        suspended: m['suspended'] == true,
        prompts: ProfilePrompt.listFrom(m['prompts']),
        languages: _strings(m['languages']),
        religion: _nonEmpty(m['religion']),
        intent: _nonEmpty(m['intent']),
        filters: DiscoveryFilters.fromMap(m['filters']),
        showTraditional: m['showTraditional'] == true,
        showActive: m['showActive'] != false,
        idVerified: m['idVerified'] == true,
        plus: m['plus'] == true,
      );
}

/// Private: users/{uid}/private/birth. Never shown to anyone else.
class BirthDetails {
  const BirthDetails({this.date, this.hour, this.minute, this.timeUnknown = false, this.place});

  final DateTime? date; // date part only
  final int? hour;
  final int? minute;
  final bool timeUnknown;
  final Place? place;

  bool get hasTime => hour != null && minute != null;

  BirthDetails copyWith({
    DateTime? date,
    int? hour,
    int? minute,
    bool? timeUnknown,
    Place? place,
    bool clearTime = false,
  }) =>
      BirthDetails(
        date: date ?? this.date,
        hour: clearTime ? null : (hour ?? this.hour),
        minute: clearTime ? null : (minute ?? this.minute),
        timeUnknown: timeUnknown ?? this.timeUnknown,
        place: place ?? this.place,
      );

  Map<String, dynamic> toMap() => {
        if (date != null) 'year': date!.year,
        if (date != null) 'month': date!.month,
        if (date != null) 'day': date!.day,
        'hour': timeUnknown ? null : hour,
        'minute': timeUnknown ? null : minute,
        'timeUnknown': timeUnknown,
        if (place != null) 'place': place!.toMap(),
      };

  /// Payload for the calc_kundli Cloud Function.
  Map<String, dynamic> toKundliRequest() => {
        'year': date!.year,
        'month': date!.month,
        'day': date!.day,
        'hour': timeUnknown ? null : hour,
        'minute': timeUnknown ? null : minute,
        'tz': place!.tz,
        'lat': place!.lat,
        'lon': place!.lon,
      };

  static BirthDetails fromMap(Map<String, dynamic> m) {
    final y = (m['year'] as num?)?.toInt();
    final mo = (m['month'] as num?)?.toInt();
    final d = (m['day'] as num?)?.toInt();
    return BirthDetails(
      date: (y != null && mo != null && d != null) ? DateTime(y, mo, d) : null,
      hour: (m['hour'] as num?)?.toInt(),
      minute: (m['minute'] as num?)?.toInt(),
      timeUnknown: m['timeUnknown'] as bool? ?? false,
      place: Place.fromMap(m['place']),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is BirthDetails &&
      other.date == date &&
      other.hour == hour &&
      other.minute == minute &&
      other.timeUnknown == timeUnknown &&
      other.place == place;

  @override
  int get hashCode => Object.hash(date, hour, minute, timeUnknown, place);
}

/// Owner-readable summary written by the server: users/{uid}/private/stars.
class StarsSummary {
  const StarsSummary({required this.moonSign, required this.nakshatra, required this.birthTimeApprox});
  final String moonSign;
  final String nakshatra;
  final bool birthTimeApprox;

  static StarsSummary? fromMap(Map<String, dynamic>? m) {
    if (m == null || m['moonSign'] == null) return null;
    return StarsSummary(
      moonSign: m['moonSign'] as String,
      nakshatra: m['nakshatra'] as String? ?? '',
      birthTimeApprox: m['birthTimeApprox'] as bool? ?? false,
    );
  }
}

/// Whole years between [birth] and [now].
int ageOn(DateTime birth, DateTime now) {
  var age = now.year - birth.year;
  if (now.month < birth.month || (now.month == birth.month && now.day < birth.day)) age--;
  return age;
}
