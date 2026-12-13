import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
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
  Future<AuthResult> Function()? debugGitHubSignInHandler;

  static bool get supportsGitHub =>
      kIsWeb ||
      defaultTargetPlatform == TargetPlatform.android ||
      defaultTargetPlatform == TargetPlatform.iOS;

  User? get _currentUser =>
      Firebase.apps.isEmpty ? null : FirebaseAuth.instance.currentUser;

  bool get canLinkGitHub => supportsGitHub && _currentUser != null;

  bool get hasLinkedGitHub =>
      _currentUser?.providerData.any((provider) => provider.providerId == 'github.com') ?? false;

  Future<String> linkGitHub() async {
    final user = _currentUser;
    if (user == null || !supportsGitHub) return 'Sign in to NetTrace first.';
    if (hasLinkedGitHub) return 'GitHub is linked to your NetTrace account.';
    try {
      final provider = GithubAuthProvider();
      if (kIsWeb) {
        await user.linkWithPopup(provider);
      } else {
        await user.linkWithProvider(provider);
      }
      return 'GitHub is linked to your NetTrace account.';
    } on FirebaseAuthException catch (error) {
      return switch (error.code) {
        'credential-already-in-use' || 'email-already-in-use' =>
          'This GitHub account belongs to another NetTrace account.',
        'provider-already-linked' => 'GitHub is linked to your NetTrace account.',
        'requires-recent-login' => 'Sign out, sign back in, and try linking GitHub again.',
        'popup-blocked' => 'Allow pop-ups for NetTrace and try again.',
        _ => 'Could not link GitHub. Try again.',
      };
    } catch (_) {
      return 'Could not link GitHub. Try again.';
    }
  }

  Future<AuthResult> signInWithGoogle() =>
      debugGoogleSignInHandler?.call() ?? _signIn(github: false);

  Future<AuthResult> signInWithGitHub() =>
      debugGitHubSignInHandler?.call() ?? _signIn(github: true);

  Future<AuthResult> _signIn({required bool github}) async {
    final name = github ? 'GitHub' : 'Google';
    try {
      final UserCredential credential;
      if (github) {
        if (!supportsGitHub) {
          return const AuthResult(
            success: false,
            errorMessage: 'Use the web version to sign in with GitHub.',
          );
        }
        final provider = GithubAuthProvider();
        credential = kIsWeb
            ? await FirebaseAuth.instance.signInWithPopup(provider)
            : await FirebaseAuth.instance.signInWithProvider(provider);
      } else if (kIsWeb) {
        // Open the popup during the tap so the browser retains user activation.
        credential = await FirebaseAuth.instance.signInWithPopup(
          GoogleAuthProvider(),
        );
      } else {
        if (defaultTargetPlatform == TargetPlatform.windows) {
          return const AuthResult(
            success: false,
            errorMessage: 'Use the web version for Google sign-in on Windows.',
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
        provider: github ? 'github.com' : 'google',
        displayName: user.displayName,
      );
      return AuthResult(
        success: true,
        user: user,
        hasRestoredProfile: restored,
      );
    } on AccountRestrictedException {
      return const AuthResult(success: false, cancelled: true);
    } on GoogleSignInException catch (e, stackTrace) {
      debugPrint('$name sign-in failed: $e\n$stackTrace');
      if (e.code == GoogleSignInExceptionCode.canceled) {
        return const AuthResult(success: false, cancelled: true);
      }
      final detail = e.description?.trim();
      return AuthResult(
        success: false,
        errorMessage: detail != null && detail.isNotEmpty
            ? 'Google sign-in failed (${e.code.name}): $detail'
            : 'Google sign-in failed (${e.code.name}). Check your connection and try again.',
      );
    } on PlatformException catch (e, stackTrace) {
      debugPrint('$name sign-in failed: $e\n$stackTrace');
      final detail = e.message?.trim();
      return AuthResult(
        success: false,
        errorMessage: detail != null && detail.isNotEmpty
            ? '$name sign-in failed (${e.code}): $detail'
            : '$name sign-in failed (${e.code}). Check the provider settings and try again.',
      );
    } on ProfileRestoreException catch (error, stackTrace) {
      debugPrint('Could not restore the signed-in profile: $error\n$stackTrace');
      return const AuthResult(
        success: false,
        errorMessage:
            'Could not load your saved profile. Check your connection and retry.',
      );
    } on FirebaseAuthException catch (e, stackTrace) {
      debugPrint('$name sign-in failed: $e\n$stackTrace');
      if (e.code == 'popup-closed-by-user' ||
          e.code == 'cancelled-popup-request' ||
          e.code == 'web-context-canceled' ||
          e.code == 'web-context-cancelled' ||
          e.code == 'web-context-canceled-by-user') {
        return const AuthResult(success: false, cancelled: true);
      }
      final message = switch (e.code) {
        'popup-blocked' => 'Allow pop-ups for NetTrace and try again.',
        'unauthorized-domain' =>
          'This site needs approval in Firebase before you can sign in.',
        'operation-not-allowed' =>
          '$name sign-in is disabled in Firebase Authentication. Enable this provider in the Firebase console.',
        'account-exists-with-different-credential' => github
            ? 'Sign in with your original method, then open Profile and choose Link GitHub.'
            : 'Use the sign-in method you used to create this account.',
        'network-request-failed' => 'Check your connection and try again.',
        _ => '$name sign-in failed. Check the provider settings and try again.',
      };
      return AuthResult(success: false, errorMessage: message);
    } catch (error, stackTrace) {
      debugPrint('$name sign-in failed: $error\n$stackTrace');
      return AuthResult(
        success: false,
        errorMessage: 'Could not finish $name sign-in. Try again.',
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
    try {
      return await PlayerDatabaseService.instance.loadForSignedInUser(
        uid: user.uid,
        email: user.email,
        provider: provider,
        displayName: user.displayName,
      );
    } on AccountRestrictedException {
      return false;
    }
  }

  bool get isGoogleConnected {
    if (NetTraceAppState.instance.isGuest) return false;
    if (PlayerDatabaseService.instance.activeProvider == 'google.com') {
      return true;
    }
    if (Firebase.apps.isEmpty) return false;
    final user = FirebaseAuth.instance.currentUser;
    return user != null &&
        user.providerData.any((info) => info.providerId == 'google.com');
  }

  Future<void> signOutOfflineSafe() async {
    if (_googleInitialized) {
      try {
        await GoogleSignIn.instance.signOut();
      } catch (error, stackTrace) {
        debugPrint('Offline Google sign-out ignored: $error\n$stackTrace');
      }
    }
    if (Firebase.apps.isEmpty == false) {
      try {
        await FirebaseAuth.instance.signOut();
      } catch (error, stackTrace) {
        debugPrint('Offline Firebase sign-out ignored: $error\n$stackTrace');
      }
    }
    PlayerDatabaseService.instance.clearActiveSession();
    NetTraceAppState.instance.signOut();
  }

  Future<void> signOut() async {
    if (_googleInitialized) {
      try {
        await GoogleSignIn.instance.signOut();
      } catch (error, stackTrace) {
        debugPrint('Google sign-out failed: $error\n$stackTrace');
        rethrow;
      }
    }
    if (Firebase.apps.isNotEmpty) {
      try {
        await FirebaseAuth.instance.signOut();
      } catch (error, stackTrace) {
        debugPrint('Firebase sign-out failed: $error\n$stackTrace');
        rethrow;
      }
    }
    PlayerDatabaseService.instance.clearActiveSession();
    NetTraceAppState.instance.signOut();
  }

  /// Deletes the signed-in user's Firestore data and Firebase Auth account,
  /// or clears guest progress in offline mode. Returns `null` on success or a
  /// user-facing error message on failure.
  Future<String?> deleteCurrentAccount() async {
    final user = _currentUser;
    if (NetTraceAppState.instance.isGuest || user == null) {
      await PlayerDatabaseService.instance.deleteCurrentAccountData();
      return null;
    }

    try {
      final token = await user.getIdTokenResult();
      final authTime = token.authTime;
      final needsFreshAuth =
          authTime == null ||
          DateTime.now().difference(authTime) > const Duration(minutes: 4);
      if (needsFreshAuth) {
        final reauthError = await _reauthenticateUser(user);
        if (reauthError != null) return reauthError;
      }
    } catch (_) {
      // Proceed and rely on FirebaseAuth error handling below if token metadata is unavailable.
    }

    try {
      await PlayerDatabaseService.instance.deleteCurrentAccountData(
        clearSession: false,
      );
      await _deleteAuthUserWithReauthRetry(user);
      await _disconnectGoogleSafe();
      await signOutOfflineSafe();
      return null;
    } on FirebaseAuthException catch (e) {
      if (e.code == 'requires-recent-login') {
        return 'For security, sign out, sign back in, and retry Delete Account.';
      }
      return 'Could not delete account (${e.code}). Try again.';
    } catch (error) {
      return 'Could not delete account: $error';
    }
  }

  Future<void> _deleteAuthUserWithReauthRetry(User user) async {
    try {
      await user.delete();
    } on FirebaseAuthException catch (e) {
      if (e.code != 'requires-recent-login') rethrow;
      final reauthError = await _reauthenticateUser(user);
      if (reauthError != null) rethrow;
      await user.delete();
    }
  }

  Future<void> _disconnectGoogleSafe() async {
    if (!_googleInitialized) return;
    try {
      await GoogleSignIn.instance.disconnect();
    } catch (_) {}
  }

  Future<String?> _reauthenticateUser(User user) async {
    final isGitHub = user.providerData.any(
      (p) => p.providerId == 'github.com',
    );
    try {
      if (isGitHub) {
        if (!supportsGitHub) {
          return 'For security, sign out, sign back in on web, and retry.';
        }
        final provider = GithubAuthProvider();
        if (kIsWeb) {
          await user.reauthenticateWithPopup(provider);
        } else {
          await user.reauthenticateWithProvider(provider);
        }
        return null;
      }
      if (kIsWeb) {
        await user.reauthenticateWithPopup(GoogleAuthProvider());
        return null;
      }
      if (defaultTargetPlatform == TargetPlatform.windows) {
        return 'For security, sign out, sign back in, and retry.';
      }
      if (!_googleInitialized) {
        await GoogleSignIn.instance.initialize(
          serverClientId:
              '64416243371-rcu4636po7h9pinaq02r5o5iv89tusv9.apps.googleusercontent.com',
        );
        _googleInitialized = true;
      }
      final account = await GoogleSignIn.instance.authenticate();
      final token = account.authentication.idToken;
      if (token == null || token.isEmpty) {
        return 'Re-authentication did not complete. Try again.';
      }
      await user.reauthenticateWithCredential(
        GoogleAuthProvider.credential(idToken: token),
      );
      return null;
    } on FirebaseAuthException catch (e) {
      if (e.code == 'popup-closed-by-user' ||
          e.code == 'cancelled-popup-request' ||
          e.code == 'web-context-canceled' ||
          e.code == 'web-context-cancelled') {
        return 'Re-authentication cancelled.';
      }
      return 'Sign out, sign back in, and retry deleting your account.';
    } catch (_) {
      return 'Sign out, sign back in, and retry deleting your account.';
    }
  }
}
