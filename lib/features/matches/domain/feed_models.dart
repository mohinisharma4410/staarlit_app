import '../../kundli/domain/match_vibe.dart';
import '../../profile/domain/user_profile.dart';

// Cloud Function results can arrive as Map<Object?, Object?> on some
// platforms, so everything is read through these helpers.
Map<String, dynamic> asStringMap(Object? v) =>
    v is Map<Object?, Object?> ? v.map((k, val) => MapEntry('$k', val)) : <String, dynamic>{};

List<Object?> _list(Object? v) => v is List<Object?> ? v : const [];
List<String> _strings(Object? v) => _list(v).whereType<String>().toList();

class SharedInterests {
  const SharedInterests({this.cuisines = const [], this.vibes = const [], this.hobbies = const []});
  final List<String> cuisines;
  final List<String> vibes;
  final List<String> hobbies;

  bool get isEmpty => cuisines.isEmpty && vibes.isEmpty && hobbies.isEmpty;

  static SharedInterests fromMap(Object? raw) {
    final m = asStringMap(raw);
    return SharedInterests(
      cuisines: _strings(m['cuisines']),
      vibes: _strings(m['vibes']),
      hobbies: _strings(m['hobbies']),
    );
  }
}

/// Traditional checks for a pair (Phase 11). Pair-level only: never whose
/// chart has what.
class MatchChecks {
  const MatchChecks({this.points, this.mars = 'clear', this.nadi = 'ok', this.bhakoot = 'ok', this.confidence = 'high'});

  /// Ashtakoota points out of 36.
  final double? points;

  /// clear | balanced (both Manglik) | mismatch (only one is).
  final String mars;

  /// ok | cancelled (an exception applies) | dosha.
  final String nadi;
  final String bhakoot;

  /// high, or approx when a birth time is unknown.
  final String confidence;

  bool get approx => confidence == 'approx';

  static MatchChecks? fromMap(Object? raw) {
    final m = asStringMap(raw);
    if (m.isEmpty) return null;
    return MatchChecks(
      points: (m['points'] as num?)?.toDouble(),
      mars: m['mars'] as String? ?? 'clear',
      nadi: m['nadi'] as String? ?? 'ok',
      bhakoot: m['bhakoot'] as String? ?? 'ok',
      confidence: m['confidence'] as String? ?? 'high',
    );
  }
}

/// One person in the feed. Built by the server (get_feed) from public
/// profile fields plus the match result. No birth or kundli data.
class FeedCandidate {
  const FeedCandidate({
    required this.uid,
    required this.name,
    required this.age,
    required this.city,
    required this.distanceKm,
    required this.photos,
    required this.bio,
    required this.percent,
    required this.tag,
    required this.emoji,
    required this.line,
    required this.highlights,
    required this.breakdown,
    required this.shared,
    this.verified = false,
    this.idVerified = false,
    this.checks,
    this.prompts = const [],
    this.languages = const [],
    this.intent,
    this.religion,
  });

  final String uid;
  final String name;
  final int? age;
  final String city;
  final int distanceKm;
  final List<String> photos;
  final String bio;
  final int percent;
  final String tag;
  final String emoji;
  final String line;
  final List<String> highlights;
  final List<VibeBar> breakdown;
  final SharedInterests shared;

  /// Passed the selfie check (Phase 9).
  final bool verified;

  // Phase 11
  final bool idVerified;
  final MatchChecks? checks;
  final List<ProfilePrompt> prompts;
  final List<String> languages;
  final String? intent;
  final String? religion;

  static FeedCandidate fromMap(Object? raw) {
    final m = asStringMap(raw);
    return FeedCandidate(
      uid: m['uid'] as String? ?? '',
      name: m['name'] as String? ?? '',
      age: (m['age'] as num?)?.toInt(),
      city: m['city'] as String? ?? '',
      distanceKm: (m['distanceKm'] as num?)?.toInt() ?? 0,
      photos: _strings(m['photos']),
      bio: m['bio'] as String? ?? '',
      percent: (m['percent'] as num?)?.toInt() ?? 0,
      tag: m['tag'] as String? ?? '',
      emoji: m['emoji'] as String? ?? '',
      line: m['line'] as String? ?? '',
      highlights: _strings(m['highlights']),
      breakdown: [
        for (final b in _list(m['breakdown']))
          VibeBar(
            asStringMap(b)['label'] as String? ?? '',
            (asStringMap(b)['fill'] as num?)?.toDouble() ?? 0,
          ),
      ],
      shared: SharedInterests.fromMap(m['shared']),
      verified: m['verified'] == true,
      idVerified: m['idVerified'] == true,
      checks: MatchChecks.fromMap(m['checks']),
      prompts: ProfilePrompt.listFrom(_list(m['prompts']).map(asStringMap).toList()),
      languages: _strings(m['languages']),
      intent: m['intent'] as String?,
      religion: m['religion'] as String?,
    );
  }
}

/// Where the next page starts: the last card the app already has (Phase 10).
class FeedCursor {
  const FeedCursor({required this.percent, required this.distanceKm, required this.uid});
  final int percent;
  final int distanceKm;
  final String uid;

  Map<String, Object> toMap() => {'percent': percent, 'distanceKm': distanceKm, 'uid': uid};

  static FeedCursor? fromMap(Object? raw) {
    final m = asStringMap(raw);
    if (m['uid'] is! String) return null;
    return FeedCursor(
      percent: (m['percent'] as num?)?.toInt() ?? 0,
      distanceKm: (m['distanceKm'] as num?)?.toInt() ?? 0,
      uid: m['uid'] as String,
    );
  }

  /// True when [c] comes after this cursor in the ranking.
  bool precedes(FeedCandidate c) {
    if (c.percent != percent) return c.percent < percent;
    if (c.distanceKm != distanceKm) return c.distanceKm > distanceKm;
    return c.uid.compareTo(uid) > 0;
  }

  static FeedCursor of(FeedCandidate c) => FeedCursor(percent: c.percent, distanceKm: c.distanceKm, uid: c.uid);

  /// Same order as the server: higher % first, then nearer, then uid.
  static int compare(FeedCandidate a, FeedCandidate b) {
    final byPercent = b.percent.compareTo(a.percent);
    if (byPercent != 0) return byPercent;
    final byDistance = a.distanceKm.compareTo(b.distanceKm);
    return byDistance != 0 ? byDistance : a.uid.compareTo(b.uid);
  }
}

class FeedPage {
  const FeedPage({required this.status, required this.candidates, this.next});

  /// "ok", "stars_pending" while the kundli is still being computed, or
  /// "paused" while a safety review of this profile is open (Phase 9).
  final String status;
  final List<FeedCandidate> candidates;

  /// Null when there are no more people to load.
  final FeedCursor? next;

  bool get starsPending => status == 'stars_pending';
  bool get paused => status == 'paused';
  bool get hasMore => next != null;

  FeedPage without(String uid) =>
      FeedPage(status: status, candidates: candidates.where((c) => c.uid != uid).toList(), next: next);

  /// This page followed by [more] (anyone already here is skipped).
  FeedPage append(FeedPage more) {
    final have = {for (final c in candidates) c.uid};
    return FeedPage(
      status: status,
      candidates: [...candidates, ...more.candidates.where((c) => !have.contains(c.uid))],
      next: more.next,
    );
  }

  static FeedPage fromMap(Object? raw) {
    final m = asStringMap(raw);
    return FeedPage(
      status: m['status'] as String? ?? 'ok',
      candidates: [for (final c in _list(m['candidates'])) FeedCandidate.fromMap(c)],
      next: FeedCursor.fromMap(m['next']),
    );
  }
}

class SwipeResult {
  const SwipeResult({required this.matched, this.pairId});
  final bool matched;
  final String? pairId;
}

/// A mutual like, seen from the current user's side, with the chat summary
/// the server keeps on the pair document.
class MatchPair {
  const MatchPair({
    required this.id,
    required this.otherUid,
    required this.otherName,
    required this.otherPhoto,
    required this.percent,
    required this.tag,
    this.lastMessage,
    this.lastSenderId,
    this.lastMessageAt,
    this.unread = 0,
    this.theirReadAt,
    this.dayOutUnlocked = false,
    this.firstDateId,
    this.otherVerified = false,
    this.closed = false,
  });

  final String id;
  final String otherUid;
  final String otherName;
  final String? otherPhoto;
  final int? percent;
  final String? tag;
  final String? lastMessage;
  final String? lastSenderId;
  final DateTime? lastMessageAt;

  /// Messages the current user hasn't read yet.
  final int unread;

  /// When the other person last opened the chat (for "Seen").
  final DateTime? theirReadAt;

  /// Set by the server once both people confirmed they met (Phase 6).
  final bool dayOutUnlocked;
  final String? firstDateId;

  /// Phase 9: the other person passed the selfie check.
  final bool otherVerified;

  /// Phase 9: someone blocked, reported or left. No more messages or plans.
  final bool closed;

  bool get hasMessages => lastMessage != null;

  MatchPair copyWith({
    String? lastMessage,
    String? lastSenderId,
    DateTime? lastMessageAt,
    int? unread,
    DateTime? theirReadAt,
    bool? dayOutUnlocked,
    String? firstDateId,
    bool? closed,
  }) =>
      MatchPair(
        id: id,
        otherUid: otherUid,
        otherName: otherName,
        otherPhoto: otherPhoto,
        percent: percent,
        tag: tag,
        lastMessage: lastMessage ?? this.lastMessage,
        lastSenderId: lastSenderId ?? this.lastSenderId,
        lastMessageAt: lastMessageAt ?? this.lastMessageAt,
        unread: unread ?? this.unread,
        theirReadAt: theirReadAt ?? this.theirReadAt,
        dayOutUnlocked: dayOutUnlocked ?? this.dayOutUnlocked,
        firstDateId: firstDateId ?? this.firstDateId,
        otherVerified: otherVerified,
        closed: closed ?? this.closed,
      );

  /// [m] must already have Firestore Timestamps converted to DateTime.
  static MatchPair fromMap(String id, Map<String, dynamic> m, String myUid) {
    final users = _strings(m['users']);
    final other = users.firstWhere((u) => u != myUid, orElse: () => '');
    final person = asStringMap(asStringMap(m['people'])[other]);
    final unread = asStringMap(m['unread'])[myUid];
    final readAt = asStringMap(m['readAt'])[other];
    final lastAt = m['lastMessageAt'];
    return MatchPair(
      id: id,
      otherUid: other,
      otherName: person['name'] as String? ?? '',
      otherPhoto: person['photo'] as String?,
      percent: (m['matchPercent'] as num?)?.toInt(),
      tag: m['tag'] as String?,
      lastMessage: m['lastMessage'] as String?,
      lastSenderId: m['lastSenderId'] as String?,
      lastMessageAt: lastAt is DateTime ? lastAt : null,
      unread: unread is num ? unread.toInt() : 0,
      theirReadAt: readAt is DateTime ? readAt : null,
      dayOutUnlocked: m['dayOutUnlocked'] == true,
      firstDateId: m['firstDateId'] as String?,
      otherVerified: person['verified'] == true,
      closed: m['closed'] == true,
    );
  }
}

class FeedFailure implements Exception {
  const FeedFailure(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Cards per page (the server allows up to 50).
const feedPageSize = 20;

/// People who liked me and are waiting (Phase 11). Without Plus only the
/// count and their match % come back, never who they are.
class LikesYou {
  const LikesYou({required this.count, required this.unlocked, this.candidates = const [], this.teasers = const []});
  final int count;
  final bool unlocked;
  final List<FeedCandidate> candidates;
  final List<({int percent, String emoji})> teasers;

  static LikesYou fromMap(Object? raw) {
    final m = asStringMap(raw);
    return LikesYou(
      count: (m['count'] as num?)?.toInt() ?? 0,
      unlocked: m['unlocked'] == true,
      candidates: [for (final c in _list(m['candidates'])) FeedCandidate.fromMap(c)],
      teasers: [
        for (final t in _list(m['teasers']))
          (percent: (asStringMap(t)['percent'] as num?)?.toInt() ?? 0, emoji: asStringMap(t)['emoji'] as String? ?? '✨'),
      ],
    );
  }
}

abstract class FeedRepository {
  /// [me] is the signed-in user's profile. The Firebase version ignores it
  /// (the server reads the profile itself); the demo version filters with it.
  Future<FeedPage> loadFeed(UserProfile me, {FeedCursor? after});

  Future<SwipeResult> swipe(String targetUid, {required bool like});

  /// Who liked me and is still waiting for an answer (Phase 11).
  Future<LikesYou> likesYou(UserProfile me);

  /// Mutual likes for [uid], newest first.
  Stream<List<MatchPair>> watchPairs(String uid);
}

/// interestedIn ids ("men", "women", "everyone") -> genders covered.
bool wantsGender(List<String> interestedIn, String? gender) {
  if (gender == null) return false;
  return interestedIn.any((i) =>
      i == 'everyone' || (i == 'men' && gender == 'man') || (i == 'women' && gender == 'woman'));
}
