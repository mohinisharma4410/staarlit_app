import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/beta/application/beta_providers.dart';
import '../../features/beta/domain/beta_models.dart';
import '../../features/beta/presentation/update_screen.dart';
import '../../features/chat/application/chat_providers.dart';
import '../../features/itinerary/presentation/unlock_celebration.dart';
import '../../features/matches/application/feed_providers.dart';
import '../../features/presence/presence_providers.dart';
import '../../shared/widgets/ui_kit.dart';
import '../router.dart' show Routes;

/// Bottom-tab shell. Each tab keeps its own navigation stack.
class AppShell extends ConsumerWidget {
  const AppShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  static const _chatsIndex = 1;

  static const _destinations = [
    FloatingNavItem(icon: Icons.auto_awesome_outlined, selectedIcon: Icons.auto_awesome, label: 'Matches'),
    FloatingNavItem(icon: Icons.chat_bubble_outline_rounded, selectedIcon: Icons.chat_bubble_rounded, label: 'Chats'),
    FloatingNavItem(icon: Icons.local_cafe_outlined, selectedIcon: Icons.local_cafe, label: 'Plan a Date'),
    FloatingNavItem(icon: Icons.map_outlined, selectedIcon: Icons.map, label: 'Day Out'),
    FloatingNavItem(icon: Icons.person_outline_rounded, selectedIcon: Icons.person_rounded, label: 'Profile'),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unread = ref.watch(unreadTotalProvider);
    ref.listen(pairsProvider, (prev, next) async {
      final fresh = newlyUnlocked(prev?.valueOrNull, next.valueOrNull ?? const []);
      if (fresh.isEmpty || !context.mounted) return;
      final go = await showUnlockCelebration(context, fresh.first);
      // go() (not goBranch) so an open chat on top is closed too.
      if (go && context.mounted) context.go(Routes.dayOut);
    });
    final destinations = [
      for (var i = 0; i < _destinations.length; i++)
        i == _chatsIndex && unread > 0
            ? FloatingNavItem(
                icon: _destinations[i].icon,
                selectedIcon: _destinations[i].selectedIcon,
                label: _destinations[i].label,
                badge: unread,
              )
            : _destinations[i],
    ];
    return PresenceKeeper(
      child: Scaffold(
      body: Column(
        children: [
          const UpdateBanner(),
          Expanded(
            child: MediaQuery.removePadding(
              context: context,
              // The banner already took the status-bar space when it's showing.
              removeTop: ref.watch(updateStatusProvider) == UpdateStatus.available &&
                  !ref.watch(updateBannerClosedProvider),
              child: navigationShell,
            ),
          ),
        ],
      ),
      bottomNavigationBar: FloatingNavBar(
        items: destinations,
        index: navigationShell.currentIndex,
        onSelect: (index) => navigationShell.goBranch(
          index,
          initialLocation: index == navigationShell.currentIndex,
        ),
      ),
    ),
    );
  }
}
