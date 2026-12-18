import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import 'ui_kit.dart';

/// Circular match-% badge. Fills up and counts to [percent] the first time it
/// appears (Phase 10), unless the phone asks for reduced motion.
class MatchRing extends StatelessWidget {
  const MatchRing({super.key, required this.percent, this.size = 64, this.animate = true});

  final int percent;
  final double size;
  final bool animate;

  static const duration = Duration(milliseconds: 900);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final still = !animate || MediaQuery.disableAnimationsOf(context);
    return Semantics(
      label: '$percent percent match',
      excludeSemantics: true,
      child: SizedBox.square(
        dimension: size,
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: still ? percent.toDouble() : 0, end: percent.toDouble()),
          duration: still ? Duration.zero : duration,
          curve: Curves.easeOutCubic,
          builder: (context, value, _) => Stack(
            alignment: Alignment.center,
            children: [
              SizedBox.square(
                dimension: size,
                child: CustomPaint(
                  painter: SweepRingPainter(
                    value: value / 100,
                    stroke: size * 0.1,
                    track: isDark ? AppColors.nightCard : AppColors.sageMist,
                  ),
                ),
              ),
              Text(
                '${value.round()}%',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontFamily: 'Fraunces',
                  fontWeight: FontWeight.w700,
                  fontSize: size * 0.26,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
