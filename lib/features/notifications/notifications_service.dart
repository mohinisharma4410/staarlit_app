import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

/// Push notifications: register this device for the signed-in user, and
/// report which chat to open when a notification is tapped.
abstract class NotificationsService {
  Future<void> register(String uid);

  /// Call before signing out (needs the user's auth to remove the token).
  Future<void> unregister(String uid);

  /// Pair ids from tapped notifications, including the one that launched the app.
  Stream<String> openedPairIds();

  /// Which kinds of push this person wants (Phase 11). All on by default.
  Future<NotificationPrefs> loadPrefs(String uid);
  Future<void> savePrefs(String uid, NotificationPrefs prefs);
}

/// Kinds of push, each one can be switched off. The server checks these
/// before sending (functions/matching/chat.py: push_allowed).
class NotificationPrefs {
  const NotificationPrefs({this.matches = true, this.messages = true, this.dates = true, this.likes = true});
  final bool matches;
  final bool messages;
  final bool dates;
  final bool likes;

  NotificationPrefs copyWith({bool? matches, bool? messages, bool? dates, bool? likes}) => NotificationPrefs(
        matches: matches ?? this.matches,
        messages: messages ?? this.messages,
        dates: dates ?? this.dates,
        likes: likes ?? this.likes,
      );

  Map<String, bool> toMap() => {'matches': matches, 'messages': messages, 'dates': dates, 'likes': likes};

  static NotificationPrefs fromMap(Object? raw) {
    final m = raw is Map<Object?, Object?> ? raw : const <Object?, Object?>{};
    return NotificationPrefs(
      matches: m['matches'] != false,
      messages: m['messages'] != false,
      dates: m['dates'] != false,
      likes: m['likes'] != false,
    );
  }
}

/// Marks an opened notification that should open the Day Out plan, not the chat.
const dayOutPrefix = 'dayOut:';

/// An opened "Someone likes you" notification: open Likes you (Phase 12).
const likesYouTarget = 'likes:';

class NoopNotificationsService implements NotificationsService {
  @override
  Future<void> register(String uid) async {}

  @override
  Future<void> unregister(String uid) async {}

  @override
  Stream<String> openedPairIds() => const Stream.empty();

  static final _prefs = <String, NotificationPrefs>{};

  @override
  Future<NotificationPrefs> loadPrefs(String uid) async => _prefs[uid] ?? const NotificationPrefs();

  @override
  Future<void> savePrefs(String uid, NotificationPrefs prefs) async => _prefs[uid] = prefs;
}

/// Tokens are stored in users/{uid}/private/fcm (owner write, server read).
class FirebaseNotificationsService implements NotificationsService {
  FirebaseNotificationsService({FirebaseMessaging? messaging, FirebaseFirestore? db})
      : _messaging = messaging ?? FirebaseMessaging.instance,
        _db = db ?? FirebaseFirestore.instance;

  final FirebaseMessaging _messaging;
  final FirebaseFirestore _db;
  StreamSubscription<String>? _refresh;

  DocumentReference<Map<String, dynamic>> _doc(String uid) =>
      _db.collection('users').doc(uid).collection('private').doc('fcm');

  Future<void> _save(String uid, String token) => _doc(uid).set({
        'tokens': FieldValue.arrayUnion([token]),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

  @override
  Future<void> register(String uid) async {
    try {
      final settings = await _messaging.requestPermission();
      if (settings.authorizationStatus == AuthorizationStatus.denied) return;
      final token = await _messaging.getToken();
      if (token != null) await _save(uid, token);
      await _refresh?.cancel();
      _refresh = _messaging.onTokenRefresh.listen((t) => _save(uid, t));
    } catch (_) {
      // Push is a nice-to-have; never block the app on it.
    }
  }

  @override
  Future<void> unregister(String uid) async {
    try {
      await _refresh?.cancel();
      _refresh = null;
      final token = await _messaging.getToken();
      if (token != null) {
        await _doc(uid).set({'tokens': FieldValue.arrayRemove([token])}, SetOptions(merge: true));
      }
    } catch (_) {
      // Best effort: the server also prunes dead tokens when a push fails.
    }
  }

  @override
  Future<NotificationPrefs> loadPrefs(String uid) async {
    final snap = await _doc(uid).get();
    return NotificationPrefs.fromMap(snap.data()?['prefs']);
  }

  @override
  Future<void> savePrefs(String uid, NotificationPrefs prefs) =>
      _doc(uid).set({'prefs': prefs.toMap(), 'updatedAt': FieldValue.serverTimestamp()}, SetOptions(merge: true));

  /// The pair id, prefixed with "dayOut:" for Day Out notifications (Phase 7),
  /// or [likesYouTarget] for "Someone likes you" (Phase 12).
  static String? _pairId(RemoteMessage m) {
    if (m.data['type'] == 'likes') return likesYouTarget;
    final id = m.data['pairId'];
    if (id is! String || id.isEmpty) return null;
    return m.data['type'] == 'dayOut' ? '$dayOutPrefix$id' : id;
  }

  @override
  Stream<String> openedPairIds() async* {
    final initial = await _messaging.getInitialMessage();
    final first = initial == null ? null : _pairId(initial);
    if (first != null) yield first;
    yield* FirebaseMessaging.onMessageOpenedApp.map(_pairId).where((id) => id != null).map((id) => id!);
  }
}
