import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:starlit/shared/widgets/motion.dart';
import 'package:starlit/shared/widgets/starlit_logo.dart';

Widget _app(Widget child, {bool still = false}) => MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: still),
        child: Scaffold(body: Center(child: child)),
      ),
    );

void main() {
  testWidgets('the logo draws in and settles, and replays its glint on tap', (tester) async {
    await tester.pumpWidget(_app(const StarlitLogo(size: 96)));
    await tester.pumpAndSettle();
    expect(find.byType(StarlitLogo), findsOneWidget);
    await tester.tap(find.byType(StarlitLogo));
    await tester.pumpAndSettle();
  });

  testWidgets('the mark alone, half drawn, does not animate', (tester) async {
    await tester.pumpWidget(_app(const StarlitLogo(size: 130, tile: false, progress: 0.45)));
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('entrance animations finish, and are skipped with reduced motion', (tester) async {
    await tester.pumpWidget(_app(const Entrance(index: 3, child: Text('hello'))));
    expect(tester.hasRunningAnimations, isTrue);
    await tester.pumpAndSettle();
    expect(find.text('hello'), findsOneWidget);

    await tester.pumpWidget(_app(const Entrance(key: Key('b'), index: 3, child: Text('still')), still: true));
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('sparkle burst plays once per like', (tester) async {
    await tester.pumpWidget(_app(const SparkleBurst(play: 0)));
    await tester.pumpWidget(_app(const SparkleBurst(play: 1)));
    expect(tester.hasRunningAnimations, isTrue);
    await tester.pumpAndSettle();
    expect(tester.hasRunningAnimations, isFalse);
  });
}
