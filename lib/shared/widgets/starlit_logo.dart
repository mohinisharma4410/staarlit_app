import 'dart:ui' as ui;

import 'package:flutter/material.dart';

/// The Starlit logo, "Wish": a shooting star whose trail draws a heart.
/// Same art as assets/brand/logo.svg, drawn live so it can animate: the trail
/// draws itself in, then the star pops with a glow. Hover or tap replays the
/// glint. With reduced motion it simply appears.
class StarlitLogo extends StatefulWidget {
  const StarlitLogo({super.key, this.size = 96, this.tile = true, this.animate = true, this.progress});

  final double size;

  /// The full app icon (night tile with rounded corners), or the mark alone
  /// for dark backgrounds.
  final bool tile;

  /// Draw in on first show.
  final bool animate;

  /// Fix how much of the trail is drawn (0..1) instead of animating, e.g. half
  /// while something is still loading.
  final double? progress;

  @override
  State<StarlitLogo> createState() => _StarlitLogoState();
}

class _StarlitLogoState extends State<StarlitLogo> with TickerProviderStateMixin {
  late final AnimationController _draw = AnimationController(vsync: this, duration: const Duration(milliseconds: 1500));
  late final AnimationController _glint = AnimationController(vsync: this, duration: const Duration(milliseconds: 700));
  var _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (widget.animate && !still && widget.progress == null) {
      _draw.forward();
    } else {
      _draw.value = 1;
    }
  }

  @override
  void dispose() {
    _draw.dispose();
    _glint.dispose();
    super.dispose();
  }

  void _replayGlint() {
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (!still && !_glint.isAnimating && _draw.isCompleted) _glint.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Starlit',
      image: true,
      child: MouseRegion(
        onEnter: (_) => _replayGlint(),
        child: GestureDetector(
          onTap: _replayGlint,
          child: SizedBox.square(
            dimension: widget.size,
            child: AnimatedBuilder(
              animation: Listenable.merge([_draw, _glint]),
              builder: (context, _) => CustomPaint(
                painter: _LogoPainter(
                  t: widget.progress ?? _draw.value,
                  glint: _glint.value,
                  tile: widget.tile,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LogoPainter extends CustomPainter {
  _LogoPainter({required this.t, required this.glint, required this.tile});
  final double t;
  final double glint;
  final bool tile;

  static const _pink = Color(0xFFF7C6D0);
  static const _sky = [
    (18.0, 20.0, .9), (80.0, 16.0, .7), (86.0, 46.0, .6), (14.0, 58.0, .6), //
    (24.0, 84.0, .8), (84.0, 84.0, .7), (60.0, 10.0, .5),
  ];

  /// The heart trail, on the 100-unit grid of logo.svg.
  static Path _trail(double s) => Path()
    ..moveTo(50 * s, 75 * s)
    ..lineTo(30 * s, 55 * s)
    ..cubicTo(22 * s, 47 * s, 19 * s, 34 * s, 28 * s, 26 * s)
    ..cubicTo(36 * s, 19 * s, 50 * s, 26 * s, 50 * s, 36 * s)
    ..cubicTo(50 * s, 29 * s, 57 * s, 23 * s, 66 * s, 24 * s);

  /// The four-point sparkle, softly waisted, same as the SVG.
  static Path _spark(Offset c, double r, {double w = .15}) {
    final k = r * w;
    return Path()
      ..moveTo(c.dx, c.dy - r)
      ..quadraticBezierTo(c.dx + k, c.dy - k, c.dx + r, c.dy)
      ..quadraticBezierTo(c.dx + k, c.dy + k, c.dx, c.dy + r)
      ..quadraticBezierTo(c.dx - k, c.dy + k, c.dx - r, c.dy)
      ..quadraticBezierTo(c.dx - k, c.dy - k, c.dx, c.dy - r)
      ..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide / 100;
    final box = Offset.zero & Size.square(100 * s);

    if (tile) {
      canvas.save();
      canvas.clipRRect(RRect.fromRectAndRadius(box, Radius.circular(22.5 * s)));
      canvas.drawRect(
        box,
        Paint()
          ..shader = ui.Gradient.linear(Offset.zero, Offset(40 * s, 100 * s), const [Color(0xFF34363B), Color(0xFF17181B)]),
      );
      canvas.drawRect(
        box,
        Paint()
          ..shader = ui.Gradient.radial(Offset(80 * s, 85 * s), 60 * s, [
            const Color(0xFFB5D99C).withValues(alpha: .16),
            const Color(0xFFB5D99C).withValues(alpha: 0),
          ]),
      );
      canvas.drawRect(
        box,
        Paint()
          ..shader = ui.Gradient.radial(Offset(20 * s, 18 * s), 55 * s, [
            _pink.withValues(alpha: .09),
            _pink.withValues(alpha: 0),
          ]),
      );
      final dot = Paint()..color = const Color(0xFFF7F7F4).withValues(alpha: .55);
      for (final (x, y, r) in _sky) {
        canvas.drawCircle(Offset(x * s, y * s), r * s, dot);
      }
    }

    // The mark sits 3 units low so it looks centred (as in logo.svg).
    canvas.save();
    canvas.translate(0, 3 * s);

    // Trail: draws itself in over the first 70%.
    final drawn = Curves.easeInOutCubic.transform((t / .7).clamp(0.0, 1.0));
    if (drawn > 0) {
      final path = _trail(s);
      final metric = path.computeMetrics().first;
      final part = metric.extractPath(0, metric.length * drawn);
      canvas.drawPath(
        part,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.2 * s
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..shader = ui.Gradient.linear(
            Offset(50 * s, 76 * s),
            Offset(68 * s, 24 * s),
            [_pink.withValues(alpha: 0), _pink.withValues(alpha: .55), Colors.white],
            const [0, .45, 1],
          ),
      );
    }

    // Star: pops in over the last 40%, then glints on hover.
    final pop = Curves.easeOutBack.transform(((t - .6) / .4).clamp(0.0, 1.0));
    if (pop > 0) {
      final g = Curves.easeOut.transform(glint) * (1 - glint) * 4; // 0 -> 1 -> 0
      final c = Offset(70 * s, 25 * s);
      final r = 10.5 * s * pop * (1 + .18 * g);
      canvas.save();
      canvas.translate(c.dx, c.dy);
      canvas.rotate((1 - pop) * .6 + g * .35);
      canvas.translate(-c.dx, -c.dy);
      canvas.drawPath(
        _spark(c, r * 1.05),
        Paint()
          ..color = _pink.withValues(alpha: .85)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, 3 * s * (1 + g)),
      );
      canvas.drawPath(_spark(c, r), Paint()..color = Colors.white);
      canvas.restore();
    }
    canvas.restore();

    if (tile) {
      canvas.drawRect(
        box,
        Paint()
          ..shader = ui.Gradient.linear(Offset.zero, Offset(0, 50 * s), [
            Colors.white.withValues(alpha: .1),
            Colors.white.withValues(alpha: 0),
          ]),
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_LogoPainter old) => old.t != t || old.glint != glint || old.tile != tile;
}
