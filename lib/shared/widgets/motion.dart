import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';

/// Motion for Starlit: calm, quick, never in the way. Everything here turns
/// itself off when the phone asks for reduced motion.
bool reduceMotion(BuildContext context) => MediaQuery.maybeDisableAnimationsOf(context) ?? false;

/// Page change: the new page fades in and rises a few pixels while the old
/// one dims and settles back a touch. Used for Android, web and desktop
/// (iOS keeps its native slide and back-swipe).
class GracefulPageTransitionsBuilder extends PageTransitionsBuilder {
  const GracefulPageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (reduceMotion(context)) return FadeTransition(opacity: animation, child: child);
    final incoming = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic, reverseCurve: Curves.easeInCubic);
    final outgoing = CurvedAnimation(parent: secondaryAnimation, curve: Curves.easeOutCubic);
    return FadeTransition(
      opacity: incoming,
      child: SlideTransition(
        position: Tween(begin: const Offset(0, 0.035), end: Offset.zero).animate(incoming),
        child: FadeTransition(
          opacity: Tween(begin: 1.0, end: 0.9).animate(outgoing),
          child: ScaleTransition(scale: Tween(begin: 1.0, end: 0.985).animate(outgoing), child: child),
        ),
      ),
    );
  }
}

/// Fades and lifts a child in when it first appears. Give list items their
/// [index] for a gentle stagger (capped, so long lists don't wait).
class Entrance extends StatefulWidget {
  const Entrance({super.key, required this.child, this.index = 0, this.offset = 16});
  final Widget child;
  final int index;
  final double offset;

  @override
  State<Entrance> createState() => _EntranceState();
}

class _EntranceState extends State<Entrance> with SingleTickerProviderStateMixin {
  static const _run = 420;
  static const _step = 45;
  late final int _delay = math.min(widget.index, 8) * _step;
  late final AnimationController _c = AnimationController(vsync: this, duration: Duration(milliseconds: _run + _delay));
  late final Animation<double> _t = CurvedAnimation(
    parent: _c,
    curve: Interval(_delay / (_run + _delay), 1, curve: Curves.easeOutCubic),
  );
  var _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (reduceMotion(context)) {
      _c.value = 1;
    } else {
      _c.forward();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _t,
        child: widget.child,
        builder: (context, child) => Opacity(
          opacity: _t.value,
          child: Transform.translate(offset: Offset(0, (1 - _t.value) * widget.offset), child: child),
        ),
      );
}

/// A soft shimmering placeholder while something loads.
class Skeleton extends StatefulWidget {
  const Skeleton({super.key, this.width, this.height = 16, this.radius = 12, this.circle = false});
  final double? width;
  final double height;
  final double radius;
  final bool circle;

  @override
  State<Skeleton> createState() => _SkeletonState();
}

class _SkeletonState extends State<Skeleton> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (reduceMotion(context)) {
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
    final dark = Theme.of(context).brightness == Brightness.dark;
    final base = dark ? AppColors.nightCard : const Color(0xFFEDEEE9);
    final shine = dark ? const Color(0xFF34363A) : const Color(0xFFF8F9F5);
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final x = -1.5 + _c.value * 3;
        return Container(
          width: widget.circle ? widget.height : widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            shape: widget.circle ? BoxShape.circle : BoxShape.rectangle,
            borderRadius: widget.circle ? null : BorderRadius.circular(widget.radius),
            gradient: LinearGradient(
              begin: Alignment(x - 1, -0.3),
              end: Alignment(x + 1, 0.3),
              colors: [base, shine, base],
            ),
          ),
        );
      },
    );
  }
}

/// A one-shot ring of little sparkles flying out, for a like. Change [play]
/// (e.g. a counter) to fire it again.
class SparkleBurst extends StatefulWidget {
  const SparkleBurst({super.key, required this.play, this.size = 160, this.color = AppColors.petal});
  final int play;
  final double size;
  final Color color;

  @override
  State<SparkleBurst> createState() => _SparkleBurstState();
}

class _SparkleBurstState extends State<SparkleBurst> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 700));

  @override
  void didUpdateWidget(SparkleBurst old) {
    super.didUpdateWidget(old);
    if (old.play != widget.play && !reduceMotion(context)) _c.forward(from: 0);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: SizedBox.square(
          dimension: widget.size,
          child: AnimatedBuilder(
            animation: _c,
            builder: (context, _) => _c.isAnimating
                ? CustomPaint(painter: _BurstPainter(_c.value, widget.color))
                : const SizedBox.shrink(),
          ),
        ),
      );
}

class _BurstPainter extends CustomPainter {
  _BurstPainter(this.t, this.color);
  final double t;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final out = Curves.easeOutCubic.transform(t);
    final fade = 1 - Curves.easeIn.transform(t);
    for (var i = 0; i < 10; i++) {
      final a = i * math.pi / 5 + 0.3;
      final d = size.shortestSide * (0.18 + 0.3 * out) * (i.isEven ? 1 : 0.8);
      final p = c + Offset(math.cos(a), math.sin(a)) * d;
      final r = (i.isEven ? 7.0 : 4.5) * (1 - 0.4 * out);
      final paint = Paint()..color = (i % 3 == 0 ? AppColors.sage : color).withValues(alpha: fade);
      final k = r * 0.15;
      canvas.drawPath(
        Path()
          ..moveTo(p.dx, p.dy - r)
          ..quadraticBezierTo(p.dx + k, p.dy - k, p.dx + r, p.dy)
          ..quadraticBezierTo(p.dx + k, p.dy + k, p.dx, p.dy + r)
          ..quadraticBezierTo(p.dx - k, p.dy + k, p.dx - r, p.dy)
          ..quadraticBezierTo(p.dx - k, p.dy - k, p.dx, p.dy - r)
          ..close(),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_BurstPainter old) => old.t != t;
}

/// Leans its child gently towards the mouse (web and desktop), like a card
/// you're about to pick up. No effect on touch screens.
class HoverTilt extends StatefulWidget {
  const HoverTilt({super.key, required this.child, this.maxAngle = 0.06, this.enabled = true});
  final Widget child;
  final double maxAngle;
  final bool enabled;

  @override
  State<HoverTilt> createState() => _HoverTiltState();
}

class _HoverTiltState extends State<HoverTilt> {
  Offset _tilt = Offset.zero;

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled || reduceMotion(context)) return widget.child;
    return LayoutBuilder(builder: (context, box) {
      return MouseRegion(
        onHover: (e) => setState(() => _tilt = Offset(
              (e.localPosition.dx / box.maxWidth) * 2 - 1,
              (e.localPosition.dy / box.maxHeight) * 2 - 1,
            )),
        onExit: (_) => setState(() => _tilt = Offset.zero),
        child: TweenAnimationBuilder<Offset>(
          tween: Tween(end: _tilt),
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          child: widget.child,
          builder: (context, t, child) => Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..setEntry(3, 2, 0.0012)
              ..rotateX(-t.dy * widget.maxAngle)
              ..rotateY(t.dx * widget.maxAngle),
            child: child,
          ),
        ),
      );
    });
  }
}
