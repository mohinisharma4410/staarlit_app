import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

/// "Active now" (Phase 12). The app writes presence/{uid}.lastSeen (server
/// time) when it opens and every [pingEvery] while it stays open. Someone is
/// active if that was under [activeFor] ago.
abstract class PresenceService {
  static const pingEvery = Duration(minutes: 2);
  static const activeFor = Duration(minutes: 5);

  Future<void> ping(String uid);

  /// Stop sharing: removes the doc so nobody sees "Active now".
  Future<void> clear(String uid);

  Stream<bool> watchActive(String uid);
}

class FirebasePresenceService implements PresenceService {
  FirebasePresenceService({FirebaseFirestore? db}) : _db = db ?? FirebaseFirestore.instance;
  final FirebaseFirestore _db;

  DocumentReference<Map<String, dynamic>> _doc(String uid) => _db.collection('presence').doc(uid);

  @override
  Future<void> ping(String uid) async {
    try {
      await _doc(uid).set({'lastSeen': FieldValue.serverTimestamp()});
    } catch (_) {
      // A hint only.
    }
  }

  @override
  Future<void> clear(String uid) async {
    try {
      await _doc(uid).delete();
    } catch (_) {}
  }

  /// Re-checked every 30 s, so "Active now" disappears on its own.
  @override
  Stream<bool> watchActive(String uid) {
    late final StreamController<bool> out;
    StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? sub;
    Timer? tick;
    DateTime? seen;
    void emit() {
      final t = seen;
      out.add(t != null && DateTime.now().difference(t) < PresenceService.activeFor);
    }

    out = StreamController<bool>(
      onListen: () {
        sub = _doc(uid).snapshots().listen((s) {
          final v = s.data()?['lastSeen'];
          seen = v is Timestamp ? v.toDate() : null;
          emit();
        }, onError: (Object _) => out.add(false));
        tick = Timer.periodic(const Duration(seconds: 30), (_) => emit());
      },
      onCancel: () async {
        tick?.cancel();
        await sub?.cancel();
      },
    );
    return out.stream.distinct();
  }
}

/// Demo mode: a couple of the sample people are "online".
class DemoPresenceService implements PresenceService {
  static const online = {'m5', 'm2', 'p1', 'p3'};

  @override
  Future<void> ping(String uid) async {}

  @override
  Future<void> clear(String uid) async {}

  @override
  Stream<bool> watchActive(String uid) => Stream.value(online.contains(uid));
}
