import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../auth/application/auth_providers.dart';
import '../profile/application/profile_providers.dart';
import 'presence_service.dart';

final presenceServiceProvider = Provider<PresenceService>((ref) {
  return ref.watch(firebaseReadyProvider) ? FirebasePresenceService() : DemoPresenceService();
});

/// Whether [uid] has the app open right now. Always false while I've turned
/// off "Show when I'm active" (it works both ways).
final activeNowProvider = StreamProvider.autoDispose.family<bool, String>((ref, uid) {
  final mine = ref.watch(currentProfileProvider.select((p) => p.valueOrNull?.showActive ?? true));
  if (!mine || uid.isEmpty) return Stream.value(false);
  return ref.watch(presenceServiceProvider).watchActive(uid);
});

/// Wrap the signed-in part of the app: pings presence when the app opens,
/// every couple of minutes while it's in front, and stops when it isn't.
class PresenceKeeper extends ConsumerStatefulWidget {
  const PresenceKeeper({super.key, required this.child});
  final Widget child;

  @override
  ConsumerState<PresenceKeeper> createState() => _PresenceKeeperState();
}

class _PresenceKeeperState extends ConsumerState<PresenceKeeper> {
  late final AppLifecycleListener _life;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _life = AppLifecycleListener(onResume: _start, onPause: _stop, onHide: _stop);
    WidgetsBinding.instance.addPostFrameCallback((_) => _start());
  }

  String? get _uid => ref.read(authStateProvider).valueOrNull?.uid;
  bool get _sharing => ref.read(currentProfileProvider).valueOrNull?.showActive ?? true;

  void _start() {
    if (!mounted) return;
    _timer?.cancel();
    final uid = _uid;
    if (uid == null || !_sharing) return;
    final presence = ref.read(presenceServiceProvider);
    presence.ping(uid);
    _timer = Timer.periodic(PresenceService.pingEvery, (_) {
      if (_sharing) presence.ping(uid);
    });
  }

  void _stop() {
    _timer?.cancel();
    _timer = null;
  }

  @override
  void dispose() {
    _stop();
    _life.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Turning sharing off removes the doc straight away; on, pings again.
    ref.listen(currentProfileProvider.select((p) => p.valueOrNull?.showActive ?? true), (prev, next) {
      final uid = _uid;
      if (uid == null || prev == next) return;
      if (next) {
        _start();
      } else {
        _stop();
        ref.read(presenceServiceProvider).clear(uid);
      }
    });
    return widget.child;
  }
}
