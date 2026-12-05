import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nettrace_development/state/app_state.dart';
import 'package:nettrace_development/widget/top_bar_modals.dart';
import 'package:nettrace_development/widget/virtual_thumbstick.dart';

void main() {
  test('Touch control preferences persist and clamp to supported sizes', () {
    final state = NetTraceAppState.instance;
    final snapshot = state.toAccountSnapshotJson();
    addTearDown(() => state.applyAccountSnapshotJson(snapshot));

    state
      ..setLeftHandedControls(true)
      ..setTouchControlScale(1.2);
    final saved = state.toAccountSnapshotJson();
    expect(saved['leftHandedControls'], isTrue);
    expect(saved['touchControlScale'], 1.2);

    state
      ..setLeftHandedControls(false)
      ..setTouchControlScale(2);
    expect(state.touchControlScale, 1.3);
    state.applyAccountSnapshotJson(saved);
    expect(state.leftHandedControls, isTrue);
    expect(state.touchControlScale, 1.2);
  });

  testWidgets('Settings let players test movement and action inputs', (
    tester,
  ) async {
    final state = NetTraceAppState.instance;
    final snapshot = state.toAccountSnapshotJson();
    addTearDown(() => state.applyAccountSnapshotJson(snapshot));
    state
      ..setLeftHandedControls(false)
      ..setTouchControlScale(1);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showSettingsModal(context),
              child: const Text('Open settings'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open settings'));
    await tester.pumpAndSettle();

    final handednessRow = find.ancestor(
      of: find.text('LEFT-HANDED CONTROLS'),
      matching: find.byType(Row),
    );
    await tester.tap(
      find.descendant(of: handednessRow, matching: find.text('OFF')),
    );
    await tester.pumpAndSettle();
    expect(state.leftHandedControls, isTrue);

    final sizeSlider = find.byType(Slider);
    await tester.ensureVisible(sizeSlider);
    await tester.drag(sizeSlider, const Offset(90, 0));
    await tester.pumpAndSettle();
    expect(state.touchControlScale, greaterThan(1));

    await tester.tap(find.text('TEST TOUCH CONTROLS'));
    await tester.pumpAndSettle();
    expect(find.byType(VirtualThumbstick), findsOneWidget);

    final stick = tester.getRect(find.byType(VirtualThumbstick));
    final gesture = await tester.startGesture(stick.center);
    await gesture.moveTo(stick.center + const Offset(22, 0));
    await tester.pump();
    expect(find.text('MOVING RIGHT'), findsOneWidget);
    await gesture.up();
    await tester.pump();

    await tester.tap(find.text('TEST ACTION'));
    await tester.pump();
    expect(find.text('ACTION INPUT RECEIVED'), findsOneWidget);

    await tester.tap(find.text('X').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('DONE'));
    await tester.pumpAndSettle();
  });
}
