import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../app/theme/app_colors.dart';
import '../../../shared/widgets/decor.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../../shared/widgets/motion.dart';
import '../../profile/application/profile_providers.dart';
import '../../profile/domain/user_profile.dart';
import '../../safety/domain/safety_models.dart';
import '../../safety/presentation/report_sheet.dart';
import '../application/feed_providers.dart';
import '../domain/feed_models.dart';
import 'filters_sheet.dart';
import 'its_a_match_screen.dart';
import 'likes_you_screen.dart';
import 'widgets/match_card.dart';
import 'widgets/profile_sheet.dart';
import 'widgets/swipe_deck.dart';

/// The swipe deck (Phase 11). Ranked by match %, filtered on the server by
/// the person's own filters. Likes you and Filters sit in the header.
class MatchesScreen extends ConsumerStatefulWidget {
  const MatchesScreen({super.key});

  @override
  ConsumerState<MatchesScreen> createState() => _MatchesScreenState();
}

class _MatchesScreenState extends ConsumerState<MatchesScreen> {
  final _deck = GlobalKey<SwipeDeckState>();
  final _busy = <String>{};
  final _precached = <String>{};

  /// Warm the next cards' photos, and fetch the next page before the deck
  /// runs out (Phase 10 pre-fetch).
  void _prefetch(FeedPage page) {
    final upcoming = page.candidates.skip(1).take(3);
    final urls = [for (final c in upcoming) if (c.photos.isNotEmpty) c.photos.first].where(_precached.add).toList();
    final nearEnd = page.hasMore && page.candidates.length <= FeedController.prefetchWhenLeft;
    if (urls.isEmpty && !nearEnd) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final images = ref.read(photoStorageProvider);
      for (final url in urls) {
        precacheImage(images.imageFor(url), context, onError: (_, __) {});
      }
      if (nearEnd) ref.read(feedControllerProvider.notifier).loadMore();
    });
  }

  /// After the card has left: save the swipe, then celebrate a match.
  Future<void> _swiped(FeedCandidate c, bool like) async {
    if (_busy.contains(c.uid)) return;
    setState(() => _busy.add(c.uid));
    try {
      final result = await ref.read(feedControllerProvider.notifier).swipe(c, like: like);
      if (like) ref.invalidate(likesYouProvider); // they may have been waiting in Likes you
      if (!mounted) return;
      if (result.matched) await showItsAMatch(context, c);
    } on FeedFailure catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _busy.remove(c.uid));
    }
  }

  Future<void> _safety(FeedCandidate c) async {
    final done = await showSafetySheet(
      context,
      targetUid: c.uid,
      name: c.name,
      reportContext: const ReportContext(screen: 'feed'),
    );
    if (done) ref.read(feedControllerProvider.notifier).hide(c.uid);
  }

  @override
  Widget build(BuildContext context) {
    final feed = ref.watch(feedControllerProvider);
    final controller = ref.read(feedControllerProvider.notifier);
    final likes = ref.watch(likesYouProvider).valueOrNull;
    final filters = ref.watch(currentProfileProvider).valueOrNull?.filters;
    final count = feed.valueOrNull?.candidates.length ?? 0;

    return Scaffold(
      body: StarlitBackdrop(
        child: SafeArea(
          bottom: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(Gap.page, 20, 12, 8),
                child: ScreenHeader(
                  eyebrow: count == 0 ? 'Written in the stars' : '$count ${count == 1 ? 'person' : 'people'} for you',
                  title: 'Your matches',
                  subtitle: 'Swipe right to like, left to pass',
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton.filledTonal(
                        key: const Key('open-likes-you'),
                        tooltip: 'Likes you',
                        style: IconButton.styleFrom(backgroundColor: AppColors.paper),
                        onPressed: () => openLikesYou(context),
                        icon: Badge(
                          isLabelVisible: (likes?.count ?? 0) > 0,
                          label: Text('${likes?.count ?? 0}'),
                          backgroundColor: AppColors.rose,
                          child: const Icon(Icons.favorite_border_rounded),
                        ),
                      ),
                      const SizedBox(width: 6),
                      IconButton.filledTonal(
                        key: const Key('open-filters'),
                        tooltip: 'Filters',
                        style: IconButton.styleFrom(backgroundColor: AppColors.paper),
                        onPressed: () => showFiltersSheet(context),
                        icon: Badge(
                          isLabelVisible: (filters?.activeCount ?? 0) > 0,
                          label: Text('${filters?.activeCount ?? 0}'),
                          backgroundColor: AppColors.forest,
                          child: const Icon(Icons.tune_rounded),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: feed.when<Widget>(
                  skipLoadingOnRefresh: true,
                  loading: () => const _DeckSkeleton(),
                  error: (e, _) => EmptyState(
                    icon: Icons.cloud_off_outlined,
                    title: "Couldn't load your matches",
                    message: e is FeedFailure ? e.message : 'Check your connection and try again.',
                    footer: FilledButton(onPressed: controller.refresh, child: const Text('Try again')),
                  ),
                  data: (page) => _content(page, controller, filters),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _content(FeedPage page, FeedController controller, DiscoveryFilters? filters) {
    if (page.paused) {
      return const EmptyState(
        icon: Icons.shield_outlined,
        title: 'Your profile is paused',
        message: "We're reviewing a report about your profile, as we do for everyone. "
            "You can still chat with your matches. We'll let you know as soon as we're done.",
      );
    }
    if (page.starsPending) {
      return EmptyState(
        icon: Icons.auto_awesome,
        title: 'Reading your stars…',
        message: 'Your matches will appear in a moment.',
        footer: FilledButton(onPressed: controller.refresh, child: const Text('Refresh')),
      );
    }
    if (page.candidates.isEmpty) {
      final filtered = (filters?.activeCount ?? 0) > 0;
      return EmptyState(
        icon: Icons.nights_stay_outlined,
        title: "You've seen everyone for now",
        message: filtered
            ? 'Your filters are on. Loosen them to see more people.'
            : 'New people join every day. You can also widen your distance or age range.',
        footer: Wrap(
          spacing: 8,
          runSpacing: 8,
          alignment: WrapAlignment.center,
          children: [
            if (filtered)
              OutlinedButton(onPressed: () => showFiltersSheet(context), child: const Text('Edit filters'))
            else
              OutlinedButton(onPressed: () => context.push(Routes.editProfile), child: const Text('Change preferences')),
            FilledButton(onPressed: controller.refresh, child: const Text('Refresh')),
          ],
        ),
      );
    }
    _prefetch(page);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 110), // room for the floating tab bar
      child: SwipeDeck(
        key: _deck,
        candidates: page.candidates,
        onSwiped: _swiped,
        builder: (context, c, {required top, required drag}) => MatchCard(
          candidate: c,
          interactive: top,
          drag: drag,
          busy: _busy.contains(c.uid),
          onTap: () => showProfileSheet(
            context,
            c,
            onLike: () => _deck.currentState?.swipe(like: true),
            onPass: () => _deck.currentState?.swipe(like: false),
          ),
          onLike: () => _deck.currentState?.swipe(like: true),
          onPass: () => _deck.currentState?.swipe(like: false),
          onSafety: () => _safety(c),
        ),
      ),
    );
  }
}

/// The deck while matches load: a card-shaped shimmer with its buttons.
class _DeckSkeleton extends StatelessWidget {
  const _DeckSkeleton();

  @override
  Widget build(BuildContext context) => const Padding(
        padding: EdgeInsets.fromLTRB(16, 8, 16, 110),
        child: Column(
          children: [
            Expanded(child: Skeleton(width: double.infinity, height: double.infinity, radius: 32)),
            SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Skeleton(height: 56, circle: true),
                SizedBox(width: 18),
                Skeleton(height: 72, circle: true),
                SizedBox(width: 18),
                Skeleton(height: 56, circle: true),
              ],
            ),
          ],
        ),
      );
}
