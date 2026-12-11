import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nettrace_development/main.dart';
import 'package:nettrace_development/services/auth_service.dart';
import 'package:nettrace_development/state/app_state.dart';
import 'package:nettrace_development/widget/game_button.dart';

void main() {
  testWidgets('NetTrace onboarding, repositioned top bar, and modals test', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(800, 400);
    tester.view.devicePixelRatio = 1.0;
    AuthService.instance.debugGoogleSignInHandler = () async =>
        const AuthResult(success: true);
    addTearDown(() {
      AuthService.instance.debugGoogleSignInHandler = null;
      tester.view.reset();
    });

    await tester.pumpWidget(const MyApp());

    // 1. Splash screen advances to Login
    expect(find.text('YOUR CCNA PATH STARTS HERE'), findsOneWidget);
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(seconds: 3)),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    // 2. Login advances to Account Setup after checking Terms & Conditions
    expect(find.text('SIGN UP | SIGN IN'), findsOneWidget);
    await tester.tap(find.byKey(const Key('login_terms_checkbox')));
    await tester.pump();
    await tester.tap(find.text('CONTINUE WITH GOOGLE'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));

    // 3. Account Setup stores Full Name, Nickname, Age (14+), and Role in NetTraceAppState
    final textFields = find.byType(TextField);
    final setupRoute = ModalRoute.of(tester.element(textFields.first))!;
    expect(setupRoute.animation!.value, inExclusiveRange(0.0, 1.0));
    await tester.pump(const Duration(milliseconds: 330));
    await tester.enterText(textFields.at(0), 'John Clerigo');
    await tester.enterText(textFields.at(1), 'NetTracer');
    await tester.enterText(textFields.at(2), '16');
    await tester.tap(find.bySemanticsLabel('Submit Profile'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));

    expect(find.text('NETTRACER'), findsOneWidget);
    expect(NetTraceAppState.instance.userAge, 16);
    expect(NetTraceAppState.instance.accountRole, NetTraceAppState.roleStudent);

    // 4. Top-right Notes button opens CCNA Reference and Scratchpad
    await tester.tap(find.bySemanticsLabel('Notes'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 90));
    final notes = find.text('STUDY NOTES');
    final notesRoute = ModalRoute.of(tester.element(notes))!;
    expect(notesRoute.animation!.value, inExclusiveRange(0.0, 1.0));
    await tester.pump(const Duration(milliseconds: 210));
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
    await tester.ensureVisible(motionRow);
    await tester.tap(find.descendant(of: motionRow, matching: find.text('ON')));
    await tester.pump();
    expect(NetTraceAppState.instance.backgroundMotion, isFalse);
    expect(
      find.image(
        const AssetImage('assets/background_assets/NetTrace_lab_still.png'),
      ),
      findsOneWidget,
    );

    await tester.ensureVisible(find.text('DONE'));
    await tester.tap(find.text('DONE'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
  });

  testWidgets('Menu buttons enter in order and Instructor Mode opens', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(806, 360);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      NetTraceAppState.instance.signOut();
      tester.view.reset();
    });

    NetTraceAppState.instance.setProfile(
      fullName: 'Instructor User',
      nickname: 'PROF',
      accountRole: NetTraceAppState.roleInstructor,
      userAge: 28,
    );

    await tester.pumpWidget(const MyApp());
    tester
        .state<NavigatorState>(find.byType(Navigator))
        .pushReplacementNamed<void, void>('/main-menu');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));

    Finder button(String label) => find.byWidgetPredicate(
      (widget) => widget is GameButton && widget.semanticLabel == label,
    );
    final start = button('Start Game');
    final instructor = button('Instructor Mode');
    final enteringStart = tester.getTopLeft(start).dx;
    final enteringInstructor = tester.getTopLeft(instructor).dx;

    await tester.pump(const Duration(milliseconds: 350));
    final startTravel = tester.getTopLeft(start).dx - enteringStart;
    final instructorTravel =
        tester.getTopLeft(instructor).dx - enteringInstructor;
    expect(instructorTravel, greaterThan(startTravel + 5));

    await tester.tap(instructor);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('Instructor Mode'), findsOneWidget);
    expect(find.text('Sign in to use classroom tasks.'), findsOneWidget);
  });

  testWidgets('Student account shows locked Instructor Mode and blocks /instructor', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(806, 360);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      NetTraceAppState.instance.signOut();
      tester.view.reset();
    });

    NetTraceAppState.instance.setProfile(
      fullName: 'Student User',
      nickname: 'STUD1',
      accountRole: NetTraceAppState.roleStudent,
      userAge: 18,
    );

    await tester.pumpWidget(const MyApp());
    tester
        .state<NavigatorState>(find.byType(Navigator))
        .pushReplacementNamed<void, void>('/main-menu');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    Finder button(String label) => find.byWidgetPredicate(
      (widget) => widget is GameButton && widget.semanticLabel == label,
    );
    expect(button('Start Game'), findsOneWidget);
    final instructor = button('Instructor Mode');
    expect(instructor, findsOneWidget);
    expect(find.text('LOCKED'), findsOneWidget);

    await tester.tap(instructor);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(
      find.text('Your account is not in the Instructor role.'),
      findsOneWidget,
    );
    expect(find.text('INSTRUCTOR ACCESS ONLY'), findsNothing);

    tester
        .state<NavigatorState>(find.byType(Navigator))
        .pushNamed<void>('/instructor');
    await tester.pumpAndSettle();
    expect(find.text('INSTRUCTOR ACCESS ONLY'), findsOneWidget);
  });

  testWidgets('Game buttons rebound after a tap', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: GameButton(
              defaultAsset: 'assets/buttons_icon/instructor_mode_buttons/instructorMode_default.png',
              width: 210,
              height: 36,
              semanticLabel: 'Instructor Mode',
              onTap: () {},
            ),
          ),
        ),
      ),
    );
    final instructor = find.byType(GameButton);

    final face = find.descendant(
      of: instructor,
      matching: find.byType(Opacity),
    );
    final restingWidth = tester.getRect(face).width;
    await tester.tap(instructor);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 51));
    expect(tester.getRect(face).width, lessThan(restingWidth));
    await tester.pump(const Duration(milliseconds: 90));
    expect(tester.getRect(face).width, greaterThan(restingWidth));
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.getRect(face).width, closeTo(restingWidth, 0.01));
  });

  testWidgets('Game pages and dialogs respect reduced motion', (tester) async {
    tester.view.physicalSize = const Size(800, 400);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);

    await tester.pumpWidget(const MyApp());
    tester
        .state<NavigatorState>(find.byType(Navigator))
        .pushReplacementNamed<void, void>('/main-menu');
    await tester.pump();
    final notesButton = find.bySemanticsLabel('Notes');
    final page = ModalRoute.of(tester.element(notesButton))!;
    expect(page.animation!.isCompleted, isTrue);
    expect(page.reverseTransitionDuration, Duration.zero);
    expect(
      find.image(
        const AssetImage('assets/background_assets/NetTrace_lab_still.png'),
      ),
      findsOneWidget,
    );

    await tester.tap(notesButton);
    await tester.pump();
    final notes = find.text('STUDY NOTES');
    final dialog = ModalRoute.of(tester.element(notes))!;
    expect(dialog.animation!.isCompleted, isTrue);
    await tester.tap(find.text('X'));
    await tester.pump();
    expect(notes, findsNothing);
  });
}
