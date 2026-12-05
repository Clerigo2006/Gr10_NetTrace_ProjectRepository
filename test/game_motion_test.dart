import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nettrace_development/widget/game_pressable.dart';
import 'package:nettrace_development/widget/game_transitions.dart';

void main() {
  testWidgets('Material buttons pop on tap and return to resting size', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: GamePressFeedback(
              child: ElevatedButton(
                onPressed: () {},
                child: const Text('Apply'),
              ),
            ),
          ),
        ),
      ),
    );

    final button = find.byType(ElevatedButton);
    final restingWidth = tester.getRect(button).width;

    await tester.tap(button);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 35));
    expect(tester.getRect(button).width, lessThan(restingWidth));

    await tester.pump(const Duration(milliseconds: 65));
    expect(tester.getRect(button).width, greaterThan(restingWidth));

    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.getRect(button).width, closeTo(restingWidth, 0.01));
  });

  testWidgets('press feedback respects reduced-motion settings', (
    tester,
  ) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: GamePressFeedback(
              child: ElevatedButton(
                onPressed: () {},
                child: const Text('Apply'),
              ),
            ),
          ),
        ),
      ),
    );

    final button = find.byType(ElevatedButton);
    final restingWidth = tester.getRect(button).width;
    await tester.tap(button);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 220));

    expect(tester.getRect(button).width, closeTo(restingWidth, 0.01));
  });

  testWidgets('game overlays fade, slide, and pop into place', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () {
                  showGameOverlay<void>(
                    context: context,
                    barrierLabel: 'Test overlay',
                    builder: (_) => const Center(
                      child: SizedBox(
                        key: Key('overlay-card'),
                        width: 200,
                        height: 100,
                        child: ColoredBox(color: Colors.blue),
                      ),
                    ),
                  );
                },
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 35));

    final card = find.byKey(const Key('overlay-card'));
    final enteringRect = tester.getRect(card);
    final enteringFade = tester.widget<FadeTransition>(
      find.ancestor(of: card, matching: find.byType(FadeTransition)),
    );
    expect(enteringRect.width, lessThan(200));
    expect(enteringRect.height, lessThan(100));
    expect(enteringFade.opacity.value, lessThan(1));

    await tester.pump(const Duration(milliseconds: 220));
    final settledRect = tester.getRect(card);
    final settledFade = tester.widget<FadeTransition>(
      find.ancestor(of: card, matching: find.byType(FadeTransition)),
    );
    expect(settledRect.width, closeTo(200, 0.01));
    expect(settledRect.height, closeTo(100, 0.01));
    expect(enteringRect.center.dy, greaterThan(settledRect.center.dy));
    expect(settledFade.opacity.value, 1);
  });
}
