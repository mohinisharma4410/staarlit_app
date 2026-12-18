import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../shared/widgets/decor.dart';
import '../../../../shared/widgets/match_ring.dart';
import '../../../../shared/widgets/ui_kit.dart';
import '../../../profile/application/profile_providers.dart';
import '../../../profile/domain/profile_options.dart';
import '../../../safety/presentation/widgets/verified_badge.dart';
import '../../domain/feed_models.dart';

/// Someone's full profile from the deck: photos, prompts, the basics, why
/// your stars align and the traditional checks. Like / pass at the bottom.
Future<void> showProfileSheet(BuildContext context, FeedCandidate c, {VoidCallback? onLike, VoidCallback? onPass}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (context) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.92,
      minChildSize: 0.5,
      maxChildSize: 0.96,
      builder: (context, scroll) => ProfileSheet(candidate: c, scroll: scroll, onLike: onLike, onPass: onPass),
    ),
  );
}

class ProfileSheet extends ConsumerWidget {
  const ProfileSheet({super.key, required this.candidate, this.scroll, this.onLike, this.onPass});
  final FeedCandidate candidate;
  final ScrollController? scroll;
  final VoidCallback? onLike;
  final VoidCallback? onPass;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final c = candidate;
    final images = ref.watch(photoStorageProvider);
    final traditional = ref.watch(currentProfileProvider).valueOrNull?.showTraditional ?? false;

    Widget section(String title, List<Widget> children) => Padding(
          padding: const EdgeInsets.only(top: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Eyebrow(title),
              const SizedBox(height: 10),
              ...children,
            ],
          ),
        );

    final about = <Widget>[
      if (c.intent != null)
        PillTag(text: labelFor(ProfileOptions.intents, c.intent), icon: Icons.favorite_border_rounded, background: AppColors.pink, foreground: AppColors.rose),
      if (c.city.isNotEmpty) PillTag(text: c.city, icon: Icons.place_outlined),
      for (final l in c.languages) PillTag(text: labelFor(ProfileOptions.languages, l), icon: Icons.translate_rounded),
      if (c.religion != null) PillTag(text: labelFor(ProfileOptions.religions, c.religion), icon: Icons.self_improvement_rounded),
    ];

    return Stack(
      children: [
        ListView(
          controller: scroll,
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 120),
          children: [
            // Photos, swipeable.
            SizedBox(
              height: 360,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(28),
                child: c.photos.isEmpty
                    ? AuraPortrait(seed: c.uid, name: c.name)
                    : PageView(
                        children: [
                          for (final url in c.photos)
                            Stack(
                              fit: StackFit.expand,
                              children: [
                                AuraPortrait(seed: c.uid, name: c.name),
                                Image(
                                  image: images.imageFor(url),
                                  fit: BoxFit.cover,
                                  alignment: const Alignment(0, -0.4),
                                  errorBuilder: (context, error, stack) => const SizedBox.shrink(),
                                ),
                              ],
                            ),
                        ],
                      ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Flexible(
                  child: Text(c.age == null ? c.name : '${c.name}, ${c.age}', style: theme.textTheme.headlineMedium),
                ),
                if (c.verified) ...[const SizedBox(width: 8), const VerifiedBadge(size: 22)],
                if (c.idVerified) ...[
                  const SizedBox(width: 6),
                  const PillTag(text: 'ID verified', icon: Icons.badge_rounded, background: AppColors.blush, foreground: AppColors.pistachioInk, dense: true),
                ],
              ],
            ),
            if (about.isNotEmpty) ...[
              const SizedBox(height: 12),
              Wrap(spacing: 8, runSpacing: 8, children: about),
            ],
            for (final p in c.prompts)
              Padding(
                padding: const EdgeInsets.only(top: 16),
                child: SoftCard(
                  padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(p.question, style: theme.textTheme.labelLarge?.copyWith(color: AppColors.pistachioInk)),
                      const SizedBox(height: 6),
                      Text(p.answer, style: theme.textTheme.titleLarge?.copyWith(height: 1.3)),
                    ],
                  ),
                ),
              ),
            if (c.bio.isNotEmpty)
              section('In their words', [Text('“${c.bio}”', style: theme.textTheme.bodyLarge?.copyWith(color: scheme.onSurfaceVariant))]),
            section('Why your stars align', [
              Row(
                children: [
                  MatchRing(percent: c.percent, size: 72),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${c.emoji}  ${c.tag}', style: theme.textTheme.titleMedium),
                        const SizedBox(height: 4),
                        Text(c.line, style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant)),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              for (final bar in c.breakdown) ...[
                Row(
                  children: [
                    Expanded(child: Text(bar.label, style: theme.textTheme.bodyMedium)),
                    Text(_word(bar.fill), style: theme.textTheme.labelMedium?.copyWith(color: scheme.onSurfaceVariant)),
                  ],
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: LinearProgressIndicator(
                    value: bar.fill,
                    minHeight: 8,
                    backgroundColor: scheme.brightness == Brightness.dark ? AppColors.nightCard : AppColors.sageMist,
                    valueColor: const AlwaysStoppedAnimation(AppColors.sageDeep),
                  ),
                ),
                const SizedBox(height: 12),
              ],
            ]),
            if (c.checks != null) section(traditional ? 'Kundli checks' : 'Traditional checks', _checks(context, c.checks!, traditional)),
          ],
        ),
        if (onLike != null || onPass != null)
          Positioned(
            left: 0,
            right: 0,
            bottom: 16,
            child: SafeArea(
              top: false,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircleAction(
                    icon: Icons.close_rounded,
                    tooltip: 'Pass',
                    onPressed: onPass == null
                        ? null
                        : () {
                            Navigator.of(context).pop();
                            onPass!();
                          },
                  ),
                  const SizedBox(width: 22),
                  CircleAction(
                    icon: Icons.favorite_rounded,
                    tooltip: 'Like ${c.name}',
                    primary: true,
                    size: 72,
                    onPressed: onLike == null
                        ? null
                        : () {
                            Navigator.of(context).pop();
                            onLike!();
                          },
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  /// Plain words by default; kundli terms when the person asked for them
  /// (Profile → Show kundli terms).
  static List<Widget> _checks(BuildContext context, MatchChecks k, bool traditional) {
    final theme = Theme.of(context);
    Widget row(IconData icon, Color color, String title, String detail) => Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: color, size: 22),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: theme.textTheme.titleSmall),
                    Text(detail, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                  ],
                ),
              ),
            ],
          ),
        );
    const good = Icons.check_circle_rounded;
    const fine = Icons.verified_outlined;
    const care = Icons.error_outline_rounded;

    final mars = switch (k.mars) {
      'balanced' => row(fine, AppColors.sageDeep, traditional ? 'Manglik: both of you' : 'Mars energy: balanced',
          traditional ? 'Both charts are Manglik, so the dosha cancels out.' : 'You share the same Mars energy, so it evens out.'),
      'mismatch' => row(care, AppColors.rose, traditional ? 'Manglik mismatch' : 'Mars energy differs',
          traditional
              ? 'One chart has an active Manglik dosha. Many families look at remedies or the full charts.'
              : 'Only one of you has strong Mars energy. Some families like to look at this together.'),
      _ => row(good, AppColors.sageDeep, traditional ? 'Manglik: no dosha' : 'Mars energy: in tune', 'Nothing to look at here.'),
    };
    Widget koota(String status, String plain, String term) => switch (status) {
          'cancelled' => row(fine, AppColors.sageDeep, traditional ? '$term dosha, cancelled' : '$plain: fine',
              traditional ? 'A classic exception applies, so it is not counted against you.' : 'There is a small dip, but a classic exception covers it.'),
          'dosha' => row(care, AppColors.rose, traditional ? '$term dosha' : '$plain needs care',
              traditional ? 'No exception applies. Worth discussing if this matters to your family.' : 'This one is a little weaker between you.'),
          _ => row(good, AppColors.sageDeep, traditional ? '$term: no dosha' : '$plain: in tune', 'Looks good.'),
        };

    return [
      mars,
      koota(k.nadi, 'Long-term harmony', 'Nadi'),
      koota(k.bhakoot, 'Emotional bond', 'Bhakoot'),
      if (traditional && k.points != null)
        row(Icons.auto_awesome_rounded, AppColors.pistachioInk, 'Gun Milan: ${_points(k.points!)} / 36',
            '18 or more is traditionally considered a good match.'),
      if (k.approx)
        row(Icons.schedule_rounded, AppColors.inkMuted, 'Approximate',
            "One of you doesn't know their exact birth time, and the Moon changed star that day, so this match is a close estimate."),
    ];
  }

  static String _points(double p) => p == p.roundToDouble() ? p.toStringAsFixed(0) : p.toStringAsFixed(1);

  static String _word(double fill) {
    if (fill >= 0.99) return 'Perfect';
    if (fill >= 0.7) return 'Strong';
    if (fill >= 0.4) return 'Good';
    if (fill > 0) return 'Growing';
    return 'Room to grow';
  }
}
