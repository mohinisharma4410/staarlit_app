import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../app/theme/app_colors.dart';
import '../../../shared/widgets/decor.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../../shared/widgets/match_ring.dart';
import '../../../shared/widgets/motion.dart';
import '../../../shared/widgets/ui_kit.dart';
import '../../profile/application/profile_providers.dart';
import '../application/feed_providers.dart';
import '../data/demo_feed_repository.dart';
import '../domain/feed_models.dart';
import 'its_a_match_screen.dart';
import 'widgets/profile_sheet.dart';

/// Also where a "Someone likes you" notification lands (Routes.likesYou).
Future<void> openLikesYou(BuildContext context) => context.push(Routes.likesYou);

/// People who liked you and are waiting for your answer. Liking back makes
/// the match straight away. Without Plus: how many, and their match %, blurred.
class LikesYouScreen extends ConsumerWidget {
  const LikesYouScreen({super.key});

  Future<void> _answer(BuildContext context, WidgetRef ref, FeedCandidate c, bool like) async {
    try {
      final result = await ref.read(feedRepositoryProvider).swipe(c.uid, like: like);
      ref.read(feedControllerProvider.notifier).hide(c.uid);
      ref.invalidate(likesYouProvider);
      if (result.matched && context.mounted) await showItsAMatch(context, c);
    } on FeedFailure catch (e) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  void _unlock(BuildContext context, WidgetRef ref) {
    final repo = ref.read(feedRepositoryProvider);
    if (repo is DemoFeedRepository) {
      repo.plus = true; // demo: Plus is free
      ref.invalidate(likesYouProvider);
      return;
    }
    // Payments aren't wired up yet; Plus is switched on server-side (users/{uid}.plus).
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Starlit Plus is coming soon'),
        content: const Text("We'll let you know as soon as you can get it. Until then, keep swiping: "
            'anyone who liked you is already in your deck.'),
        actions: [TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('OK'))],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final likes = ref.watch(likesYouProvider);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Likes you')),
      body: StarlitBackdrop(
        sparkles: false,
        child: likes.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => EmptyState(
            icon: Icons.cloud_off_outlined,
            title: "Couldn't load your likes",
            message: e is FeedFailure ? e.message : 'Check your connection and try again.',
            footer: FilledButton(onPressed: () => ref.invalidate(likesYouProvider), child: const Text('Try again')),
          ),
          data: (l) {
            if (l.count == 0) {
              return const EmptyState(
                icon: Icons.favorite_border_rounded,
                title: 'No new likes yet',
                message: "When someone likes you, they'll wait here. We'll send you a nudge too.",
              );
            }
            return CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(Gap.page, 8, Gap.page, 12),
                  sliver: SliverToBoxAdapter(
                    child: Text(
                      l.unlocked
                          ? '${l.count} ${l.count == 1 ? 'person likes' : 'people like'} you. Like back to match.'
                          : '${l.count} ${l.count == 1 ? 'person likes' : 'people like'} you',
                      style: theme.textTheme.titleLarge,
                    ),
                  ),
                ),
                if (!l.unlocked)
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(Gap.page, 0, Gap.page, 16),
                    sliver: SliverToBoxAdapter(child: _PlusCard(onUnlock: () => _unlock(context, ref))),
                  ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(Gap.page, 0, Gap.page, 32),
                  sliver: SliverGrid.count(
                    crossAxisCount: 2,
                    mainAxisSpacing: 14,
                    crossAxisSpacing: 14,
                    childAspectRatio: 0.72,
                    children: l.unlocked
                        ? [
                            for (final (i, c) in l.candidates.indexed)
                              Entrance(
                                index: i,
                                child: _LikeTile(
                                key: ValueKey('like-tile-${c.uid}'),
                                candidate: c,
                                onTap: () => showProfileSheet(
                                  context,
                                  c,
                                  onLike: () => _answer(context, ref, c, true),
                                  onPass: () => _answer(context, ref, c, false),
                                ),
                              ),
                              ),
                          ]
                        : [
                            for (final (i, t) in l.teasers.indexed)
                              Entrance(index: i, child: _LockedTile(seed: 'teaser-$i', percent: t.percent)),
                          ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _PlusCard extends StatelessWidget {
  const _PlusCard({required this.onUnlock});
  final VoidCallback onUnlock;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SoftCard(
      gradient: AppColors.sky,
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Sparkle(size: 16, color: AppColors.sage),
              const SizedBox(width: 8),
              Text('Starlit Plus', style: theme.textTheme.titleMedium?.copyWith(color: AppColors.mist)),
            ],
          ),
          const SizedBox(height: 8),
          Text('See who likes you and match in one tap.',
              style: theme.textTheme.headlineSmall?.copyWith(color: Colors.white, height: 1.2)),
          const SizedBox(height: 16),
          GradientButton(
            key: const Key('unlock-plus'),
            label: const Text('See who likes you'),
            icon: Icons.lock_open_rounded,
            onPressed: onUnlock,
          ),
        ],
      ),
    );
  }
}

class _LockedTile extends StatelessWidget {
  const _LockedTile({required this.seed, required this.percent});
  final String seed;
  final int percent;

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Stack(
          fit: StackFit.expand,
          children: [
            ImageFiltered(
              imageFilter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
              child: AuraPortrait(seed: seed, name: '?'),
            ),
            Center(
              child: Container(
                padding: const EdgeInsets.all(5),
                decoration: const BoxDecoration(color: AppColors.paper, shape: BoxShape.circle),
                child: MatchRing(percent: percent, size: 64),
              ),
            ),
            const Positioned(
              right: 10,
              top: 10,
              child: Icon(Icons.lock_rounded, color: Colors.white, size: 20),
            ),
          ],
        ),
      );
}

class _LikeTile extends ConsumerWidget {
  const _LikeTile({super.key, required this.candidate, required this.onTap});
  final FeedCandidate candidate;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = candidate;
    final images = ref.watch(photoStorageProvider);
    return Pressable(
      child: HoverTilt(
        child: GestureDetector(
        onTap: onTap,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: Stack(
            fit: StackFit.expand,
            children: [
              AuraPortrait(seed: c.uid, name: c.name),
              if (c.photos.isNotEmpty)
                Image(
                  image: images.imageFor(c.photos.first),
                  fit: BoxFit.cover,
                  alignment: const Alignment(0, -0.4),
                  errorBuilder: (context, error, stack) => const SizedBox.shrink(),
                ),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.bottomCenter,
                    end: Alignment.center,
                    colors: [Color(0x991B1C1F), Color(0x001B1C1F)],
                  ),
                ),
              ),
              Positioned(
                left: 12,
                right: 12,
                bottom: 12,
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        c.age == null ? c.name : '${c.name}, ${c.age}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(color: Colors.white),
                      ),
                    ),
                    PillTag(text: '${c.percent}%', background: AppColors.paper, foreground: AppColors.pistachioInk, dense: true),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      ),
    );
  }
}
