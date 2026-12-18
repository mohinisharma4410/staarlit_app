import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../shared/widgets/ui_kit.dart';

/// The "selfie verified" mark next to a name: a silver-vark seal with a tick.
class VerifiedBadge extends StatelessWidget {
  const VerifiedBadge({super.key, this.size = 18, this.color = AppColors.pistachioInk});
  final double size;

  /// Colour of the tick.
  final Color color;

  @override
  Widget build(BuildContext context) => Tooltip(
        message: 'Verified: their selfie matches their photos',
        child: Semantics(
          label: 'Verified',
          child: VarkSeal(key: const Key('verified-badge'), size: size, tick: color),
        ),
      );
}
