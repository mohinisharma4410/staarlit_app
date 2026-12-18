import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../shared/widgets/motion.dart';
import '../../domain/feed_models.dart';

/// Builds one card. [drag] runs -1..1 with the top card's horizontal drag
/// (for the LIKE / NOPE stamps); [top] is false for the cards underneath.
typedef DeckCardBuilder = Widget Function(BuildContext context, FeedCandidate c, {required bool top, required double drag});

/// A Tinder-style stack: drag the top card right to like, left to pass, or
/// fling it with the buttons through [SwipeDeckState.swipe]. The next card
/// grows into place as the top one leaves. With reduced motion, cards just
/// go without flying.
class SwipeDeck extends StatefulWidget {
  const SwipeDeck({super.key, required this.candidates, required this.builder, required this.onSwiped, this.visible = 2});

  final List<FeedCandidate> candidates;
  final DeckCardBuilder builder;

  /// Called once the card has left the screen. The caller removes it from
  /// [candidates] (or puts it back if saving the swipe failed).
  final Future<void> Function(FeedCandidate c, bool like) onSwiped;

  final int visible;

  @override
  State<SwipeDeck> createState() => SwipeDeckState();
}

class SwipeDeckState extends State<SwipeDeck> with SingleTickerProviderStateMixin {
  late final AnimationController _fly = AnimationController(vsync: this);
  Offset _offset = Offset.zero;
  Animation<Offset>? _flight;
  String? _leaving; // uid of the card flying off
  final _gone = <String>{}; // flown off, waiting for the list to drop them
  var _burst = 0; // bumps on every like, to fire the sparkle burst

  static const _threshold = 0.28; // of the width
  static const _flingVelocity = 900.0;

  @override
  void initState() {
    super.initState();
    _fly.addListener(() {
      final f = _flight;
      if (f != null) setState(() => _offset = f.value);
    });
  }

  @override
  void didUpdateWidget(SwipeDeck old) {
    super.didUpdateWidget(old);
    // Forget cards the list no longer has; bring back any that reappeared (a failed swipe).
    final ids = widget.candidates.map((c) => c.uid).toSet();
    _gone.removeWhere((id) => !ids.contains(id));
  }

  @override
  void dispose() {
    _fly.dispose();
    super.dispose();
  }

  List<FeedCandidate> get _deck => widget.candidates.where((c) => !_gone.contains(c.uid)).toList();

  FeedCandidate? get top => _deck.firstOrNull;

  double _width(BuildContext context) => context.size?.width ?? MediaQuery.sizeOf(context).width;

  /// Like or pass the top card, as the buttons do.
  Future<void> swipe({required bool like}) async {
    final c = top;
    if (c == null || _leaving != null) return;
    await _flyOut(c, like ? 1 : -1, velocity: Offset.zero);
  }

  Future<void> _flyOut(FeedCandidate c, int dir, {required Offset velocity}) async {
    _leaving = c.uid;
    if (dir > 0) {
      HapticFeedback.lightImpact();
      setState(() => _burst++);
    }
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (!still) {
      final w = _width(context);
      final end = Offset(dir * w * 1.6, _offset.dy + velocity.dy * 0.12);
      _flight = Tween(begin: _offset, end: end).animate(CurvedAnimation(parent: _fly, curve: Curves.easeIn));
      _fly.duration = const Duration(milliseconds: 280);
      await _fly.forward(from: 0);
    }
    if (!mounted) return;
    setState(() {
      _gone.add(c.uid);
      _leaving = null;
      _flight = null;
      _offset = Offset.zero;
    });
    await widget.onSwiped(c, dir > 0);
    // Still in the list after the swipe: saving it failed, so show the card again.
    if (mounted && widget.candidates.any((x) => x.uid == c.uid)) {
      setState(() => _gone.remove(c.uid));
    }
  }

  void _springBack() {
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (still) {
      setState(() => _offset = Offset.zero);
      return;
    }
    _flight = Tween(begin: _offset, end: Offset.zero).animate(CurvedAnimation(parent: _fly, curve: Curves.elasticOut));
    _fly.duration = const Duration(milliseconds: 500);
    _fly.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final deck = _deck.take(widget.visible).toList();
    if (deck.isEmpty) return const SizedBox.shrink();
    return LayoutBuilder(builder: (context, box) {
      final w = box.maxWidth;
      final progress = (_offset.dx.abs() / (w * _threshold)).clamp(0.0, 1.0);
      final drag = (_offset.dx / (w * _threshold)).clamp(-1.0, 1.0);
      return Stack(
        clipBehavior: Clip.none,
        children: [
          // Bottom of the stack first; each one sits a little smaller and lower.
          for (var i = deck.length - 1; i >= 1; i--)
            Positioned.fill(
              key: ValueKey('deck-under-${deck[i].uid}'),
              child: IgnorePointer(
                child: Transform.translate(
                  offset: Offset(0, 14.0 * (i - (i == 1 ? progress : 0))),
                  child: Transform.scale(
                    scale: 1 - 0.05 * (i - (i == 1 ? progress : 0)),
                    alignment: Alignment.topCenter,
                    child: widget.builder(context, deck[i], top: false, drag: 0),
                  ),
                ),
              ),
            ),
          Positioned.fill(
            key: ValueKey('deck-top-${deck.first.uid}'),
            child: GestureDetector(
              onHorizontalDragUpdate: _leaving != null
                  ? null
                  : (d) {
                      _fly.stop();
                      setState(() => _offset += d.delta);
                    },
              onHorizontalDragEnd: _leaving != null
                  ? null
                  : (d) {
                      final vx = d.velocity.pixelsPerSecond.dx;
                      if (_offset.dx.abs() > w * _threshold || vx.abs() > _flingVelocity) {
                        final dir = (_offset.dx.abs() > 8 ? _offset.dx : vx).sign.toInt();
                        _flyOut(deck.first, dir == 0 ? 1 : dir, velocity: d.velocity.pixelsPerSecond);
                      } else {
                        _springBack();
                      }
                    },
              child: Transform.translate(
                offset: _offset,
                child: Transform.rotate(
                  angle: (_offset.dx / w) * (math.pi / 12),
                  alignment: Alignment.bottomCenter,
                  // On web and desktop the top card leans towards the mouse.
                  child: HoverTilt(
                    enabled: _offset == Offset.zero && _leaving == null,
                    maxAngle: 0.05,
                    child: widget.builder(context, deck.first, top: true, drag: drag),
                  ),
                ),
              ),
            ),
          ),
          // Sparkles fly out of the like button.
          Positioned(
            left: 0,
            right: 0,
            bottom: 36 - 90,
            child: Center(child: SparkleBurst(play: _burst, size: 180)),
          ),
        ],
      );
    });
  }
}
