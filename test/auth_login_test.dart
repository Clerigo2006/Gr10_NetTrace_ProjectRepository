import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nettrace_development/login_page.dart';
import 'package:nettrace_development/services/activity_log_service.dart';
import 'package:nettrace_development/services/auth_service.dart';
import 'package:nettrace_development/services/offline_guard_service.dart';
import 'package:nettrace_development/state/app_state.dart';

void main() {
  for (final provider in ['Google', 'GitHub']) {
    testWidgets(
      '$provider sign-in supports retry, sign-up and returning players',
      (tester) async {
        final service = AuthService.instance;
        final pending = Completer<AuthResult>();
        var attempts = 0;
        Future<AuthResult> authenticate() async {
          attempts++;
          return switch (attempts) {
            1 => await pending.future,
            2 => throw StateError('test provider unavailable'),
            3 => const AuthResult(success: true),
            _ => const AuthResult(success: true, hasRestoredProfile: true),
          };
        }

        if (provider == 'Google') {
          service.debugGoogleSignInHandler = authenticate;
        } else {
          service.debugGitHubSignInHandler = authenticate;
        }
        addTearDown(() {
          service.debugGoogleSignInHandler = null;
          service.debugGitHubSignInHandler = null;
        });
        Future<void> openLogin() => tester.pumpWidget(
          MaterialApp(
            key: UniqueKey(),
            home: const LoginPage(),
            routes: {
              '/account-setup': (_) =>
                  const Scaffold(body: Text('Choose nickname')),
              '/main-menu': (_) => const Scaffold(body: Text('Game menu')),
            },
          ),
        );
        await openLogin();
        await tester.pump(const Duration(seconds: 1));
        final button = find.text('CONTINUE WITH ${provider.toUpperCase()}');
        // Buttons stay disabled until the Terms & Conditions checkbox is checked.
        await tester.tap(button);
        await tester.pump();
        expect(attempts, 0);
        await tester.tap(find.byKey(const Key('login_terms_checkbox')));
        await tester.pump();
        await tester.tap(button);
        await tester.pump();
        expect(find.text('CONNECTING...'), findsOneWidget);
        await tester.tap(find.text('PLAY OFFLINE'));
        expect(attempts, 1);
        pending.complete(const AuthResult(success: false, cancelled: true));
        await tester.pump();
        expect(button, findsOneWidget);
        await tester.tap(button);
        await tester.pump();
        expect(find.textContaining('Could not finish'), findsOneWidget);
        await tester.tap(button);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 450));
        expect(find.text('Choose nickname'), findsOneWidget);
        await openLogin();
        await tester.pump(const Duration(seconds: 1));
        await tester.tap(find.byKey(const Key('login_terms_checkbox')));
        await tester.pump();
        await tester.tap(button);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 450));
        expect(find.text('Game menu'), findsOneWidget);
      },
    );
  }

  testWidgets('Offline Google account auto-logs out and notifies the user', (
    tester,
  ) async {
    final navKey = GlobalKey<NavigatorState>();
    final messengerKey = GlobalKey<ScaffoldMessengerState>();
    var signedOut = false;

    NetTraceAppState.instance.setProfile(
      fullName: 'Google User',
      nickname: 'GUser',
    );
    ActivityLogService.instance.clearInMemory();
    addTearDown(() {
      OfflineGuardService.instance.resetForTesting();
      NetTraceAppState.instance.signOut();
      ActivityLogService.instance.clearInMemory();
    });

    OfflineGuardService.instance.configureForTesting(
      isGoogleConnected: () => !NetTraceAppState.instance.isGuest,
      connectivityProbe: () async => false,
      signOutHandler: () async {
        signedOut = true;
        NetTraceAppState.instance.signOut();
      },
    );

    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: navKey,
        scaffoldMessengerKey: messengerKey,
        initialRoute: '/home',
        routes: {
          '/home': (_) => const Scaffold(body: Text('Main Menu Home')),
          '/login': (_) => const Scaffold(body: Text('Login Screen')),
        },
      ),
    );

    final loggedOut = await OfflineGuardService.instance.checkAndEnforce(
      navigatorKey: navKey,
      scaffoldMessengerKey: messengerKey,
    );
    await tester.pumpAndSettle();

    expect(loggedOut, isTrue);
    expect(signedOut, isTrue);
    expect(NetTraceAppState.instance.isGuest, isTrue);
    expect(find.text('Login Screen'), findsOneWidget);
    expect(
      find.text(
        'You are not connected to the internet. Signed out of your Google account.',
      ),
      findsOneWidget,
    );
    expect(
      ActivityLogService.instance.notifications.any(
        (note) => note.title == 'No internet connection',
      ),
      isTrue,
    );
  });

  testWidgets('LoginPage opens Terms & Conditions modal', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: LoginPage()));
    await tester.pump(const Duration(milliseconds: 500));

    final termsLink = find.text('TERMS & CONDITIONS');
    expect(termsLink, findsOneWidget);
    await tester.ensureVisible(termsLink);
    await tester.tap(termsLink);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.text('1. ACCEPTANCE & EDUCATIONAL PURPOSE'), findsOneWidget);
    await tester.tap(find.text('CLOSE'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('1. ACCEPTANCE & EDUCATIONAL PURPOSE'), findsNothing);
  });
}
