import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nettrace_development/login_page.dart';
import 'package:nettrace_development/services/auth_service.dart';

void main() {
  for (final provider in ['Google', 'Facebook']) {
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
          service.debugFacebookSignInHandler = authenticate;
        }
        addTearDown(() {
          service.debugGoogleSignInHandler = null;
          service.debugFacebookSignInHandler = null;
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
        await tester.tap(button);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 450));
        expect(find.text('Game menu'), findsOneWidget);
      },
    );
  }
}
