import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_facebook_auth/flutter_facebook_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:nettrace_development/services/player_database_service.dart';
import 'package:nettrace_development/state/app_state.dart';

class AuthResult {
  const AuthResult({
    required this.success,
    this.cancelled = false,
    this.hasRestoredProfile = false,
    this.errorMessage,
    this.user,
  });

  final bool success;
  final bool cancelled;
  final bool hasRestoredProfile;
  final String? errorMessage;
  final User? user;
}

class AuthService {
  AuthService._();

  static final AuthService instance = AuthService._();

  bool _googleInitialized = false;

  @visibleForTesting
  Future<AuthResult> Function()? debugGoogleSignInHandler;

  @visibleForTesting
  Future<AuthResult> Function()? debugFacebookSignInHandler;

  Future<AuthResult> signInWithGoogle() =>
      debugGoogleSignInHandler?.call() ?? _signIn(GoogleAuthProvider());

  Future<AuthResult> signInWithFacebook() =>
      debugFacebookSignInHandler?.call() ??
      _signIn(FacebookAuthProvider()..addScope('email'));

  Future<AuthResult> _signIn(AuthProvider provider) async {
    final google = provider is GoogleAuthProvider;
    final name = google ? 'Google' : 'Facebook';
    try {
      final UserCredential credential;
      if (kIsWeb) {
        // Open the popup during the tap so the browser retains user activation.
        credential = await FirebaseAuth.instance.signInWithPopup(provider);
      } else if (google) {
        if (defaultTargetPlatform == TargetPlatform.windows) {
          return const AuthResult(
            success: false,
            errorMessage: 'Use the web version for Google sign-in, or choose Facebook on Windows.',
          );
        }
        if (!_googleInitialized) {
          await GoogleSignIn.instance.initialize(
            serverClientId: '64416243371-rcu4636po7h9pinaq02r5o5iv89tusv9.apps.googleusercontent.com',
          );
          _googleInitialized = true;
        }
        final account = await GoogleSignIn.instance.authenticate();
        final token = account.authentication.idToken;
        if (token == null || token.isEmpty) {
          return const AuthResult(
            success: false,
            errorMessage:
                'Google did not return an ID token. Try signing in again.',
          );
        }
        credential = await FirebaseAuth.instance.signInWithCredential(
          GoogleAuthProvider.credential(idToken: token),
        );
      } else if (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS) {
        credential = await FirebaseAuth.instance.signInWithProvider(provider);
      } else {
        final desktop =
            defaultTargetPlatform == TargetPlatform.windows ||
            defaultTargetPlatform == TargetPlatform.macOS;
        if (!desktop) {
          return const AuthResult(
            success: false,
            errorMessage: 'Facebook sign-in is not supported on this platform.',
          );
        }
        await FacebookAuth.instance.webAndDesktopInitialize(
          appId: '2723728818059826',
          cookie: false,
          xfbml: false,
          version: 'v23.0',
        );
        final random = Random.secure();
        final nonce = base64Url.encode(
          List.generate(32, (_) => random.nextInt(256)),
        );
        final result = await FacebookAuth.instance.login(
          nonce: sha256.convert(utf8.encode(nonce)).toString(),
        );
        if (result.status == LoginStatus.cancelled) {
          return const AuthResult(success: false, cancelled: true);
        }
        if (result.status == LoginStatus.operationInProgress) {
          return const AuthResult(
            success: false,
            errorMessage: 'Facebook sign-in is already in progress. Try again.',
          );
        }
        final token = result.accessToken;
        if (result.status != LoginStatus.success || token == null) {
          return AuthResult(
            success: false,
            errorMessage:
                'Facebook sign-in failed: ${result.message ?? 'Check the Facebook app settings and try again.'}',
          );
        }
        final facebookCredential = token is LimitedToken
            ? OAuthProvider('facebook.com')
                  .credential(idToken: token.tokenString, rawNonce: nonce)
            : FacebookAuthProvider.credential(token.tokenString);
        credential = await FirebaseAuth.instance.signInWithCredential(
          facebookCredential,
        );
      }
      final user = credential.user;
      if (user == null) {
        return AuthResult(
          success: false,
          errorMessage: '$name did not finish signing you in. Try again.',
        );
      }
      final restored = await PlayerDatabaseService.instance.loadForSignedInUser(
        uid: user.uid,
        email: user.email,
        provider: name.toLowerCase(),
        displayName: user.displayName,
      );
      return AuthResult(
        success: true,
        user: user,
        hasRestoredProfile: restored,
      );
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) {
        return const AuthResult(success: false, cancelled: true);
      }
      return AuthResult(
        success: false,
        errorMessage:
            'Google sign-in failed (${e.code.name}): ${e.description ?? 'Check the Google sign-in configuration and try again.'}',
      );
    } on PlatformException catch (e) {
      final detail = e.message?.trim();
      return AuthResult(
        success: false,
        errorMessage: detail == null || detail.isEmpty
            ? '$name sign-in failed (${e.code}). Check the provider configuration and try again.'
            : '$name sign-in failed: $detail',
      );
    } on FirebaseAuthException catch (e) {
      if (e.code == 'popup-closed-by-user' ||
          e.code == 'cancelled-popup-request' ||
          e.code == 'web-context-canceled') {
        return const AuthResult(success: false, cancelled: true);
      }
      final message = switch (e.code) {
        'popup-blocked' => 'Allow pop-ups for NetTrace and try again.',
        'unauthorized-domain' =>
          'This site needs approval in Firebase before you can sign in.',
        'operation-not-allowed' =>
          '$name sign-in is disabled in Firebase Authentication. Enable this provider in the Firebase console.',
        'account-exists-with-different-credential' =>
          'Use the sign-in method you used to create this account.',
        'network-request-failed' => 'Check your connection and try again.',
        _ =>
          '$name sign-in failed (${e.code}): ${e.message ?? 'Check the provider settings and try again.'}',
      };
      return AuthResult(success: false, errorMessage: message);
    } catch (error) {
      return AuthResult(
        success: false,
        errorMessage: '$name sign-in failed: $error',
      );
    }
  }

  Future<bool> restoreSignedInSessionIfAvailable() async {
    if (Firebase.apps.isEmpty) return false;
    final User? user = FirebaseAuth.instance.currentUser;
    if (user == null) return false;
    final provider = user.providerData.isNotEmpty
        ? user.providerData.first.providerId
        : null;
    return PlayerDatabaseService.instance.loadForSignedInUser(
      uid: user.uid,
      email: user.email,
      provider: provider,
      displayName: user.displayName,
    );
  }

  Future<void> signOut() async {
    if (_googleInitialized) {
      try {
        await GoogleSignIn.instance.signOut();
      } catch (_) {}
    }
    try {
      if (defaultTargetPlatform == TargetPlatform.windows ||
          defaultTargetPlatform == TargetPlatform.macOS) {
        await FacebookAuth.instance.logOut();
      }
    } catch (_) {}
    if (Firebase.apps.isNotEmpty) {
      try {
        await FirebaseAuth.instance.signOut();
      } catch (_) {}
    }
    PlayerDatabaseService.instance.clearActiveSession();
    NetTraceAppState.instance.signOut();
  }
}
