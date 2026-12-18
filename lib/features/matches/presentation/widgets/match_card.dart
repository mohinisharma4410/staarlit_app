import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../shared/widgets/decor.dart';
import '../../../../shared/widgets/match_ring.dart';
import '../../../../shared/widgets/ui_kit.dart';
import '../../../presence/presence_providers.dart';
import '../../../profile/application/profile_providers.dart';
import '../../../safety/presentation/widgets/verified_badge.dart';
import '../../domain/feed_models.dart';

/// One person in the swipe deck: a full-height photo with story-style photo
/// bars, a frosted name plate with the match ring, LIKE / NOPE stamps that
/// follow the drag, and round pass / like / about actions on its bottom edge.
class MatchCard extends ConsumerWidget {
  const MatchCard({
    super.key,
    required this.candidate,
    required this.onLike,
    required this.onPass,
    this.onSafety,
    this.onTap,
    this.busy = false,
    this.drag = 0,
    this.interactive = true,
  });

  final FeedCandidate candidate;
  final VoidCallback onLike;
  final VoidCallback onPass;

  /// Opens the full profile ("about" sheet).
  final VoidCallback? onTap;

  /// Opens "Report or block".
  final VoidCallback? onSafety;
  final bool busy;

  /// -1 (dragged fully left) .. 1 (fully right): fades in the stamps.
  final double drag;

  /// False for the cards waiting underneath the top one.
  final bool interactive;

  static const actionSize = 72.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = candidate;
    final storage = ref.watch(photoStorageProvider);
    final images = [for (final url in c.photos) storage.imageFor(url)];

    return Stack(
      children: [
        Positioned.fill(
          bottom: actionSize / 2,
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(32),
              boxShadow: [BoxShadow(color: AppColors.shadow(0.16), blurRadius: 36, offset: const Offset(0, 16))],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(32),
              child: _CardPhotos(
                seed: c.uid,
                name: c.name,
                images: images,
                onTap: interactive ? onTap : null,
                overlay: _overlay(context, active: interactive && (ref.watch(activeNowProvider(c.uid)).valueOrNull ?? false)),
              ),
            ),
          ),
        ),
        // Only the top card has buttons (and their keys): the ones underneath
        // are hidden behind it anyway.
        if (interactive)
          Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: ExcludeSemantics(
            excluding: !interactive,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                CircleAction(
                  key: Key('pass-${c.uid}'),
                  icon: Icons.close_rounded,
                  tooltip: 'Pass',
                  onPressed: busy || !interactive ? null : onPass,
                ),
                const SizedBox(width: 18),
                CircleAction(
                  key: Key('like-${c.uid}'),
                  icon: Icons.favorite_rounded,
                  tooltip: 'Like ${c.name}',
                  primary: true,
                  size: actionSize,
                  onPressed: busy || !interactive ? null : onLike,
                ),
                const SizedBox(width: 18),
                CircleAction(
                  key: Key('why-${c.uid}'),
                  icon: Icons.auto_awesome_rounded,
                  tooltip: 'About ${c.name}',
                  color: AppColors.pistachioInk,
                  onPressed: interactive ? onTap : null,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// Distance, safety menu, stamps and the frosted name plate, over the photo.
  List<Widget> _overlay(BuildContext context, {bool active = false}) {
    final theme = Theme.of(context);
    final c = candidate;
    final checks = c.checks;
    return [
      const Positioned(
        left: 0,
        right: 0,
        bottom: 0,
        height: 260,
        child: IgnorePointer(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.bottomCenter,
                end: Alignment.topCenter,
                colors: [Color(0x661B1C1F), Color(0x001B1C1F)],
              ),
            ),
          ),
        ),
      ),
      Positioned(
        top: 22,
        left: 14,
        child: Row(
          children: [
            PillTag(
              text: '${c.distanceKm} km away',
              icon: Icons.near_me_rounded,
              background: AppColors.paper.withValues(alpha: 0.92),
              dense: true,
            ),
            if (active) ...[
              const SizedBox(width: 6),
              PillTag(
                key: const Key('card-active-now'),
                text: 'Active now',
                icon: Icons.circle,
                background: AppColors.paper.withValues(alpha: 0.92),
                foreground: AppColors.pistachioInk,
                dense: true,
              ),
            ],
          ],
        ),
      ),
      if (onSafety != null && interactive)
        Positioned(
          top: 12,
          right: 8,
          child: IconButton(
            key: Key('card-safety-${c.uid}'),
            tooltip: 'Report or block',
            style: IconButton.styleFrom(backgroundColor: AppColors.paper.withValues(alpha: 0.92)),
            icon: const Icon(Icons.more_horiz_rounded, color: AppColors.ink),
            onPressed: onSafety,
          ),
        ),
      // Stamps that follow the drag.
      Positioned(
        top: 70,
        left: 20,
        child: _Stamp(text: 'LIKE', color: AppColors.sageDeep, angle: -0.24, opacity: drag.clamp(0.0, 1.0)),
      ),
      Positioned(
        top: 70,
        right: 20,
        child: _Stamp(text: 'NOPE', color: AppColors.rose, angle: 0.24, opacity: (-drag).clamp(0.0, 1.0)),
      ),
      Positioned(
        left: 12,
        right: 12,
        bottom: actionSize / 2 + 14,
        child: GlassPanel(
          padding: const EdgeInsets.fromLTRB(16, 12, 10, 12),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            c.age == null ? c.name : '${c.name}, ${c.age}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.headlineSmall?.copyWith(color: AppColors.ink),
                          ),
                        ),
                        if (c.verified) ...[const SizedBox(width: 6), const VerifiedBadge(size: 20)],
                        if (c.idVerified) ...[
                          const SizedBox(width: 4),
                          const Tooltip(
                            message: 'ID verified with DigiLocker',
                            child: Icon(Icons.badge_rounded, size: 20, color: AppColors.pistachioInk),
                          ),
                        ],
                      ],
                    ),
                    if (c.city.isNotEmpty)
                      Text(
                        c.city,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(color: AppColors.inkMuted),
                      ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        PillTag(text: '${c.emoji}  ${c.tag}', background: AppColors.blush, foreground: AppColors.pistachioInk, dense: true),
                        if (checks?.mars == 'mismatch')
                          const PillTag(text: 'Mars differs', background: AppColors.pink, foreground: AppColors.rose, dense: true),
                        if (checks?.approx ?? false)
                          const PillTag(text: '≈ Approximate', background: AppColors.sageMist, foreground: AppColors.inkMuted, dense: true),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              MatchRing(percent: c.percent, size: 60),
            ],
          ),
        ),
      ),
    ];
  }
}

class _Stamp extends StatelessWidget {
  const _Stamp({required this.text, required this.color, required this.angle, required this.opacity});
  final String text;
  final Color color;
  final double angle;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    if (opacity <= 0.02) return const SizedBox.shrink();
    return IgnorePointer(
      child: Opacity(
        opacity: opacity,
        child: Transform.rotate(
          angle: angle,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.35),
              border: Border.all(color: color, width: 3.5),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(text, style: TextStyle(color: color, fontSize: 30, fontWeight: FontWeight.w800, letterSpacing: 2)),
          ),
        ),
      ),
    );
  }
}

/// The card's photos: tap the left or right edge to step through them
/// (story bars on top); tap the middle for [onTap]. No photos: their aura.
class _CardPhotos extends StatefulWidget {
  const _CardPhotos({required this.seed, required this.name, required this.images, required this.overlay, this.onTap});
  final String seed;
  final String name;
  final List<ImageProvider> images;
  final List<Widget> overlay;
  final VoidCallback? onTap;

  @override
  State<_CardPhotos> createState() => _CardPhotosState();
}

class _CardPhotosState extends State<_CardPhotos> {
  var _index = 0;

  @override
  Widget build(BuildContext context) {
    final images = widget.images;
    final many = images.length > 1;
    final index = images.isEmpty ? 0 : _index.clamp(0, images.length - 1);
    return LayoutBuilder(builder: (context, box) {
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapUp: (d) {
          final x = d.localPosition.dx / box.maxWidth;
          if (many && x < 0.3) {
            setState(() => _index = (index - 1).clamp(0, images.length - 1));
          } else if (many && x > 0.7) {
            setState(() => _index = (index + 1).clamp(0, images.length - 1));
          } else {
            widget.onTap?.call();
          }
        },
        child: Stack(
          fit: StackFit.expand,
          children: [
            AuraPortrait(seed: widget.seed, name: widget.name),
            if (images.isNotEmpty)
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 260),
                child: Image(
                  key: ValueKey(index),
                  image: images[index],
                  fit: BoxFit.cover,
                  alignment: const Alignment(0, -0.4),
                  frameBuilder: (context, child, frame, sync) => sync
                      ? child
                      : AnimatedOpacity(opacity: frame == null ? 0 : 1, duration: const Duration(milliseconds: 300), child: child),
                  errorBuilder: (context, error, stack) => const SizedBox.shrink(),
                ),
              ),
            if (many) Positioned(top: 10, left: 16, right: 16, child: PhotoSegments(count: images.length, index: index)),
            ...widget.overlay,
          ],
        ),
      );
    });
  }
}
