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

  testWidgets(
    'Thumbstick travel sets walking speed and a second finger leaves it unchanged',
    (tester) async {
      final samples = <Offset>[];
      await tester.pumpWidget(
        MaterialApp(
          home: Center(
            child: VirtualThumbstick(onDirectionChanged: samples.add),
          ),
        ),
      );
      final center = tester.getCenter(find.byType(VirtualThumbstick));
      final stick = await tester.startGesture(center + const Offset(12, 0));
      expect(samples.last.dx, inExclusiveRange(0, 1));
      final other = await tester.startGesture(center - const Offset(20, 0));
      await other.up();
      expect(samples.last.dx, greaterThan(0));
      await stick.moveTo(center + const Offset(38, 0));
      expect(samples.last, const Offset(1, 0));
      await stick.cancel();
      expect(samples.last, Offset.zero);
    },
  );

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

  testWidgets('Settings let players turn off music in gameplay scenes', (
    tester,
  ) async {
    final state = NetTraceAppState.instance;
    final snapshot = state.toAccountSnapshotJson();
    addTearDown(() => state.applyAccountSnapshotJson(snapshot));
    state.setInGameMusicEnabled(true);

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
    await tester.tap(find.text('Audio'));
    await tester.pumpAndSettle();

    final musicRow = find.ancestor(
      of: find.text('IN-GAME MUSIC'),
      matching: find.byType(Row),
    );
    await tester.tap(find.descendant(of: musicRow, matching: find.text('ON')));
    await tester.pumpAndSettle();
    expect(state.inGameMusicEnabled, isFalse);
    expect(
      find.descendant(of: musicRow, matching: find.text('OFF')),
      findsOneWidget,
    );

    await tester.tap(find.text('DONE'));
    await tester.pumpAndSettle();
  });

  testWidgets(
    'Floating MLBB-style joystick repositions on tap, drags to move, and returns to corner',
    (tester) async {
      final samples = <Offset>[];
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 400,
                height: 300,
                child: VirtualThumbstick(
                  floating: true,
                  onDirectionChanged: samples.add,
                ),
              ),
            ),
          ),
        ),
      );

      final zone = tester.getRect(find.byType(VirtualThumbstick));
      final stickFinder = find.descendant(
        of: find.byType(VirtualThumbstick),
        matching: find.byType(CustomPaint),
      );
      // Default resting center is bottom-left corner: (left + 14 + 39, bottom - 14 - 39)
      final restingCenter = tester.getCenter(stickFinder);
      expect(restingCenter.dx, closeTo(zone.left + 53, 1.0));
      expect(restingCenter.dy, closeTo(zone.bottom - 53, 1.0));

      // Tap near upper-right inside the movement zone -> joystick jumps there
      final tapSpot = zone.topLeft + const Offset(240, 100);
      final gesture = await tester.startGesture(tapSpot);
      await tester.pump();

      final jumpedCenter = tester.getCenter(stickFinder);
      expect(jumpedCenter.dx, closeTo(tapSpot.dx, 1.0));
      expect(jumpedCenter.dy, closeTo(tapSpot.dy, 1.0));
      expect(samples.last, Offset.zero);

      // Drag right from tapped spot -> moves right
      await gesture.moveTo(tapSpot + const Offset(30, 0));
      await tester.pump();
      expect(samples.last.dx, closeTo(1.0, 0.01));
      expect(samples.last.dy, closeTo(0.0, 0.01));

      // Second simultaneous touch elsewhere does not hijack movement
      final secondTouch = await tester.startGesture(
        zone.bottomRight - const Offset(20, 20),
      );
      await secondTouch.up();
      await tester.pump();
      expect(samples.last.dx, closeTo(1.0, 0.01));

      // Release -> stops moving and glides back to default corner
      await gesture.up();
      await tester.pumpAndSettle();
      expect(samples.last, Offset.zero);

      final returnedCenter = tester.getCenter(stickFinder);
      expect(returnedCenter.dx, closeTo(zone.left + 53, 1.0));
      expect(returnedCenter.dy, closeTo(zone.bottom - 53, 1.0));
    },
  );
}
