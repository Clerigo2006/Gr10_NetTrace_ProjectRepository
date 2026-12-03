import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nettrace_development/main.dart';
import 'package:nettrace_development/services/auth_service.dart';
import 'package:nettrace_development/state/app_state.dart';

void main() {
  testWidgets('NetTrace onboarding, repositioned top bar, and modals test',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(800, 400);
    tester.view.devicePixelRatio = 1.0;
    AuthService.instance.debugGoogleSignInHandler =
        () async => const AuthResult(success: true);
    addTearDown(() {
      AuthService.instance.debugGoogleSignInHandler = null;
      tester.view.reset();
    });

    await tester.pumpWidget(const MyApp());

    // 1. Splash screen advances to Login
    expect(find.text('YOUR CCNA PATH STARTS HERE'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 2300));
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));

    // 2. Login advances to Account Setup
    expect(find.text('SIGN UP | SIGN IN'), findsOneWidget);
    await tester.tap(find.text('CONTINUE WITH GOOGLE'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));

    // 3. Account Setup stores Full Name and Nickname in NetTraceAppState
    final textFields = find.byType(TextField);
    await tester.enterText(textFields.at(0), 'John Clerigo');
    await tester.enterText(textFields.at(1), 'NetTracer');
    await tester.tap(find.bySemanticsLabel('Submit Profile'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));

    expect(find.text('NETTRACER'), findsOneWidget);

    // 4. Top-right Notes button opens CCNA Reference and Scratchpad
    await tester.tap(find.bySemanticsLabel('Notes'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('STUDY NOTES'), findsOneWidget);
    expect(find.text('OSI MODEL'), findsOneWidget);

    await tester.tap(find.text('SCRATCHPAD'));
    await tester.pump();
    await tester.enterText(find.byType(TextField), 'vlan 10IT');
    await tester.tap(find.text('SAVE NOTES'));
    await tester.pump();
    expect(NetTraceAppState.instance.scratchpadText, 'vlan 10IT');

    await tester.tap(find.text('X'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    // 5. Top-right Profile button edits Nickname live
    await tester.tap(find.bySemanticsLabel('Profile'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('PLAYER PROFILE'), findsOneWidget);

    final profileInputs = find.byType(TextField);
    await tester.enterText(profileInputs.at(1), 'CiscoAce');
    await tester.tap(find.text('SAVE PROFILE'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('CISCOACE'), findsOneWidget);

    // 6. Top-right Settings button toggles Background Motion
    expect(NetTraceAppState.instance.backgroundMotion, isTrue);
    await tester.tap(find.bySemanticsLabel('Settings'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('SETTINGS'), findsOneWidget);

    final motionRow = find.ancestor(
      of: find.text('BACKGROUND MOTION'),
      matching: find.byType(Row),
    );
    await tester.tap(
      find.descendant(of: motionRow, matching: find.text('ON')),
    );
    await tester.pump();
    expect(NetTraceAppState.instance.backgroundMotion, isFalse);

    await tester.tap(find.text('DONE'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
  });
}
