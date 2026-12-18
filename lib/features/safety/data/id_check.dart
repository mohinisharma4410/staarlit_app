import 'package:cloud_functions/cloud_functions.dart';

import '../../profile/domain/profile_repository.dart';
import '../../profile/domain/user_profile.dart';

/// ID check with DigiLocker (Phase 11). The server builds the sign-in link
/// (OAuth 2.0 + PKCE), finishes the check when DigiLocker sends the person
/// back, and sets users/{uid}.idVerified. Only the result is kept.
abstract class IdCheckService {
  /// Returns a link to open in the browser, or null when already verified
  /// (or, in demo mode, verified straight away).
  Future<Uri?> start();
}

class IdCheckFailure implements Exception {
  const IdCheckFailure(this.message);
  final String message;
  @override
  String toString() => message;
}

class FirebaseIdCheckService implements IdCheckService {
  FirebaseIdCheckService({FirebaseFunctions? functions})
      : _functions = functions ?? FirebaseFunctions.instanceFor(region: 'asia-south1');
  final FirebaseFunctions _functions;

  @override
  Future<Uri?> start() async {
    try {
      final result = await _functions.httpsCallable('start_id_check').call<Object?>();
      final data = result.data;
      final url = data is Map<Object?, Object?> ? data['url'] : null;
      return url is String ? Uri.parse(url) : null;
    } on FirebaseFunctionsException catch (e) {
      throw IdCheckFailure(e.code == 'failed-precondition'
          ? (e.message ?? "ID check isn't available yet.")
          : "Couldn't start the ID check. Please try again.");
    }
  }
}

/// Demo mode: no DigiLocker, the badge is given straight away.
class DemoIdCheckService implements IdCheckService {
  DemoIdCheckService(this.profiles, this.uid);
  final ProfileRepository profiles;
  final String uid;

  @override
  Future<Uri?> start() async {
    final p = await profiles.getProfile(uid);
    if (p == null) return null;
    await profiles.saveProfile(UserProfile.fromMap(uid, {
      ...p.toMap(),
      'kundliReady': p.kundliReady,
      'verified': p.verified,
      'suspended': p.suspended,
      'plus': p.plus,
      'idVerified': true,
    }));
    return null;
  }
}
