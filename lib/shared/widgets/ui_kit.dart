import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';

/// Sugar Pastels components: hover/press feedback, raspberry-glazed buttons,
/// round floating actions, photo segments, typing dots, frosted glass panels,
/// a silver-vark badge and the floating tab bar.

/// Hover lift and press squeeze for anything tappable (Dribbble-style
/// feedback). On a mouse or trackpad the child rises a little; a press
/// squeezes it. Off when "reduce motion" is on.
class Pressable extends StatefulWidget {
  const Pressable({super.key, required this.child, this.enabled = true, this.lift = 3, this.pressScale = 0.96, this.hoverScale = 1.0});
  final Widget child;
  final bool enabled;
  final double lift;
  final double pressScale;
  final double hoverScale;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  var _hover = false;
  var _down = false;

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final on = widget.enabled && !still;
    final scale = !on ? 1.0 : (_down ? widget.pressScale : (_hover ? widget.hoverScale : 1.0));
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: Listener(
        onPointerDown: (_) => setState(() => _down = true),
        onPointerUp: (_) => setState(() => _down = false),
        onPointerCancel: (_) => setState(() => _down = false),
        child: AnimatedContainer(
          duration: Duration(milliseconds: _down ? 90 : 200),
          curve: Curves.easeOutCubic,
          transform: Matrix4.translationValues(0, on && _hover && !_down ? -widget.lift : 0, 0),
          child: AnimatedScale(
            scale: scale,
            duration: Duration(milliseconds: _down ? 90 : 220),
            curve: _down ? Curves.easeOut : Curves.easeOutBack,
            child: HoverScope(hovered: on && _hover, child: widget.child),
          ),
        ),
      ),
    );
  }
}

/// Lets a child read whether its [Pressable] is hovered (for glows).
class HoverScope extends InheritedWidget {
  const HoverScope({required this.hovered, required super.child});
  final bool hovered;
  static bool of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<HoverScope>()?.hovered ?? false;
  @override
  bool updateShouldNotify(HoverScope old) => old.hovered != hovered;
}

/// The big "yes" call to action: a raspberry glaze with a soft coloured
/// shadow that glows on hover. Pass [gradient] for other moods.
class GradientButton extends StatelessWidget {
  const GradientButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.height = 54,
    this.gradient = AppColors.like,
    this.foreground = Colors.white,
    this.glow = const Color(0xFFA8436A),
  });

  final Widget label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final double height;
  final Gradient gradient;
  final Color foreground;
  final Color glow;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    return Pressable(
      enabled: enabled,
      child: Builder(builder: (context) {
        final hover = HoverScope.of(context);
        return AnimatedOpacity(
          duration: const Duration(milliseconds: 150),
          opacity: enabled ? 1 : 0.5,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            decoration: BoxDecoration(
              gradient: gradient,
              borderRadius: BorderRadius.circular(height / 2),
              boxShadow: enabled
                  ? [BoxShadow(color: glow.withValues(alpha: hover ? 0.42 : 0.28), blurRadius: hover ? 28 : 18, offset: Offset(0, hover ? 12 : 8))]
                  : null,
            ),
            child: Material(
              type: MaterialType.transparency,
              child: InkWell(
                onTap: onPressed,
                borderRadius: BorderRadius.circular(height / 2),
                child: Ink(
                  // A glaze highlight along the top edge.
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(height / 2),
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.center,
                      colors: [Colors.white.withValues(alpha: 0.18), Colors.white.withValues(alpha: 0)],
                    ),
                  ),
                  child: SizedBox(
                    height: height,
                    child: DefaultTextStyle.merge(
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(color: foreground),
                      child: IconTheme.merge(
                        data: IconThemeData(color: foreground, size: 20),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              if (icon != null) ...[Icon(icon), const SizedBox(width: 8)],
                              Flexible(child: label),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      }),
    );
  }
}

/// A round floating action (pass, like, why): white, or a raspberry glaze
/// for the main one. Rises and glows on hover, squeezes on press.
class CircleAction extends StatelessWidget {
  const CircleAction({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.size = 56,
    this.primary = false,
    this.color,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final double size;
  final bool primary;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final enabled = onPressed != null;
    return Pressable(
      enabled: enabled,
      lift: 4,
      hoverScale: 1.06,
      pressScale: 0.9,
      child: Builder(builder: (context) {
        final hover = HoverScope.of(context);
        final glow = primary ? const Color(0xFFA8436A) : AppColors.shadow(1);
        return Tooltip(
          message: tooltip,
          child: AnimatedOpacity(
            duration: const Duration(milliseconds: 150),
            opacity: enabled ? 1 : 0.5,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              width: size,
              height: size,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: primary ? null : (dark ? AppColors.nightCard : AppColors.paper),
                gradient: primary ? AppColors.like : null,
                boxShadow: [
                  BoxShadow(
                    color: glow.withValues(alpha: primary ? (hover ? 0.45 : 0.32) : (hover ? 0.2 : 0.13)),
                    blurRadius: hover ? 30 : 22,
                    offset: Offset(0, hover ? 13 : 9),
                  ),
                ],
              ),
              child: Material(
                type: MaterialType.transparency,
                shape: const CircleBorder(),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: onPressed,
                  child: Icon(icon, size: size * 0.42, color: primary ? Colors.white : (color ?? Theme.of(context).colorScheme.onSurfaceVariant)),
                ),
              ),
            ),
          ),
        );
      }),
    );
  }
}

/// Story-style photo progress: one segment per photo, the current one filled.
class PhotoSegments extends StatelessWidget {
  const PhotoSegments({super.key, required this.count, required this.index});
  final int count;
  final int index;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          for (var i = 0; i < count; i++) ...[
            if (i > 0) const SizedBox(width: 5),
            Expanded(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                height: 3.5,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: i <= index ? 0.95 : 0.45),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
          ],
        ],
      );
}

/// Three dots that bob while the other person is typing.
class TypingDots extends StatefulWidget {
  const TypingDots({super.key, this.color});
  final Color? color;

  @override
  State<TypingDots> createState() => _TypingDotsState();
}

class _TypingDotsState extends State<TypingDots> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 900));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (still) {
      _c.stop();
    } else if (!_c.isAnimating) {
      _c.repeat();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.color ?? Theme.of(context).colorScheme.onSurfaceVariant;
    return Semantics(
      label: 'Typing',
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < 3; i++)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: Transform.translate(
                  offset: Offset(0, -4 * math.max(0, math.sin((_c.value * 2 * math.pi) - i * 0.9))),
                  child: Container(width: 7, height: 7, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Frosted glass over a photo or aura: white at 72% with a blur and a hairline.
class GlassPanel extends StatelessWidget {
  const GlassPanel({super.key, required this.child, this.padding = const EdgeInsets.all(14), this.radius = 22});
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            color: (dark ? AppColors.nightCard : Colors.white).withValues(alpha: dark ? 0.72 : 0.74),
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(color: Colors.white.withValues(alpha: dark ? 0.12 : 0.7)),
          ),
          child: child,
        ),
      ),
    );
  }
}

/// A round silver-vark seal with a tick: the verified mark.
class VarkSeal extends StatelessWidget {
  const VarkSeal({super.key, this.size = 18, this.tick = AppColors.forest});
  final double size;
  final Color tick;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: AppColors.vark,
          border: Border.all(color: Colors.white, width: size * 0.07),
          boxShadow: [BoxShadow(color: AppColors.shadow(0.25), blurRadius: size * 0.3, offset: Offset(0, size * 0.08))],
        ),
        child: Icon(Icons.check_rounded, size: size * 0.66, color: tick),
      );
}

/// Ring arc with a pistachio sweep on a silver track.
class SweepRingPainter extends CustomPainter {
  const SweepRingPainter({required this.value, required this.stroke, this.track = AppColors.sageMist});
  final double value; // 0..1
  final double stroke;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final r = rect.deflate(stroke / 2);
    canvas.drawArc(
      r,
      0,
      math.pi * 2,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..color = track,
    );
    if (value <= 0) return;
    final sweep = math.pi * 2 * value.clamp(0.0, 1.0);
    canvas.drawArc(
      r,
      -math.pi / 2,
      sweep,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round
        ..shader = const SweepGradient(
          colors: [AppColors.sage, AppColors.sageDeep, AppColors.pistachioInk],
          transform: GradientRotation(-math.pi / 2),
        ).createShader(r),
    );
  }

  @override
  bool shouldRepaint(SweepRingPainter old) => old.value != value || old.stroke != stroke || old.track != track;
}

/// One tab of the floating bar.
class FloatingNavItem {
  const FloatingNavItem({required this.icon, required this.selectedIcon, required this.label, this.badge = 0});
  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final int badge;
}

/// The tab bar: a white pill floating above the page, the current tab
/// marked by a pink sugar pill behind its icon.
class FloatingNavBar extends StatelessWidget {
  const FloatingNavBar({super.key, required this.items, required this.index, required this.onSelect});
  final List<FloatingNavItem> items;
  final int index;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
        child: Container(
          height: 70,
          decoration: BoxDecoration(
            color: dark ? AppColors.nightSurface : AppColors.paper,
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: theme.colorScheme.outlineVariant),
            boxShadow: [BoxShadow(color: AppColors.shadow(0.12), blurRadius: 30, offset: const Offset(0, 10))],
          ),
          child: Row(
            children: [
              for (var i = 0; i < items.length; i++)
                Expanded(
                  child: Semantics(
                    selected: i == index,
                    button: true,
                    label: items[i].label,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(24),
                      onTap: () => onSelect(i),
                      child: _NavCell(item: items[i], selected: i == index),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavCell extends StatefulWidget {
  const _NavCell({required this.item, required this.selected});
  final FloatingNavItem item;
  final bool selected;

  @override
  State<_NavCell> createState() => _NavCellState();
}

class _NavCellState extends State<_NavCell> {
  var _hover = false;

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final selected = widget.selected;
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final fg = selected ? (dark ? AppColors.sage : AppColors.pistachioInk) : theme.colorScheme.onSurfaceVariant;
    Widget icon = Icon(selected ? item.selectedIcon : item.icon, color: fg, size: 23);
    if (item.badge > 0) icon = Badge(label: Text('${item.badge}'), child: icon);
    // A little bounce when a tab becomes selected.
    icon = TweenAnimationBuilder<double>(
      key: ValueKey(selected),
      tween: Tween(begin: selected && !still ? 0.8 : 1.0, end: 1.0),
      duration: const Duration(milliseconds: 420),
      curve: Curves.elasticOut,
      child: icon,
      builder: (context, v, child) => Transform.scale(scale: v, child: child),
    );
    final pill = selected
        ? (dark ? const Color(0xFF34452E) : AppColors.blush)
        : (_hover ? AppColors.sage.withValues(alpha: dark ? 0.12 : 0.22) : Colors.transparent);
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOutCubic,
          width: selected || _hover ? 52 : 40,
          height: 30,
          decoration: BoxDecoration(
            color: pill,
            borderRadius: BorderRadius.circular(15),
          ),
          child: Center(child: icon),
        ),
        const SizedBox(height: 3),
        Text(
          item.label,
          maxLines: 1,
          overflow: TextOverflow.fade,
          softWrap: false,
          style: theme.textTheme.labelSmall?.copyWith(
            fontSize: 11,
            letterSpacing: 0.1,
            color: selected ? theme.colorScheme.onSurface : theme.colorScheme.onSurfaceVariant,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ],
    ),
    );
  }
}
