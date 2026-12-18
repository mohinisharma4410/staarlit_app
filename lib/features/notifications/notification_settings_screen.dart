import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/application/auth_providers.dart';
import 'notifications_providers.dart';
import 'notifications_service.dart';

/// Profile → Privacy & safety → Notifications (Phase 11).
class NotificationSettingsScreen extends ConsumerStatefulWidget {
  const NotificationSettingsScreen({super.key});

  @override
  ConsumerState<NotificationSettingsScreen> createState() => _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState extends ConsumerState<NotificationSettingsScreen> {
  NotificationPrefs? _prefs;

  String get _uid => ref.read(authStateProvider).valueOrNull?.uid ?? '';

  @override
  void initState() {
    super.initState();
    ref.read(notificationsProvider).loadPrefs(_uid).then((p) {
      if (mounted) setState(() => _prefs = p);
    }, onError: (_) {
      if (mounted) setState(() => _prefs = const NotificationPrefs());
    });
  }

  Future<void> _set(NotificationPrefs next) async {
    final before = _prefs;
    setState(() => _prefs = next);
    try {
      await ref.read(notificationsProvider).savePrefs(_uid, next);
    } catch (_) {
      if (!mounted) return;
      setState(() => _prefs = before);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Couldn't save. Try again.")));
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = _prefs;
    return Scaffold(
      appBar: AppBar(title: const Text('Notifications')),
      body: p == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              children: [
                SwitchListTile(
                  key: const Key('notify-matches'),
                  title: const Text('New matches'),
                  subtitle: const Text('When someone you liked likes you back'),
                  value: p.matches,
                  onChanged: (v) => _set(p.copyWith(matches: v)),
                ),
                SwitchListTile(
                  key: const Key('notify-messages'),
                  title: const Text('Messages'),
                  subtitle: const Text('New messages and date invites'),
                  value: p.messages,
                  onChanged: (v) => _set(p.copyWith(messages: v)),
                ),
                SwitchListTile(
                  key: const Key('notify-dates'),
                  title: const Text('Dates and Day Out'),
                  subtitle: const Text('Reminders, plan changes and "How did it go?"'),
                  value: p.dates,
                  onChanged: (v) => _set(p.copyWith(dates: v)),
                ),
                SwitchListTile(
                  key: const Key('notify-likes'),
                  title: const Text('Someone likes you'),
                  subtitle: const Text('At most twice a day, never with their name'),
                  value: p.likes,
                  onChanged: (v) => _set(p.copyWith(likes: v)),
                ),
                const Padding(
                  padding: EdgeInsets.fromLTRB(16, 12, 16, 24),
                  child: Text('To turn off all notifications, use your phone settings.'),
                ),
              ],
            ),
    );
  }
}
