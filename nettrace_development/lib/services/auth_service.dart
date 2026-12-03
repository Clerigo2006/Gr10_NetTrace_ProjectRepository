import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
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

  Future<AuthResult> signInWithGoogle() async {
    if (debugGoogleSignInHandler != null) {
      return debugGoogleSignInHandler!();
    }
    try {
      if (!_googleInitialized) {
        await GoogleSignIn.instance.initialize();
        _googleInitialized = true;
      }

      final GoogleSignInAccount account =
          await GoogleSignIn.instance.authenticate();
      final String? idToken = account.authentication.idToken;
      if (idToken == null || idToken.isEmpty) {
        return const AuthResult(
          success: false,
          errorMessage:
              'Missing Google ID token. Update android/app/google-services.json after adding SHA-1.',
        );
      }

      final OAuthCredential credential = GoogleAuthProvider.credential(
        idToken: idToken,
      );
      final UserCredential userCred =
          await FirebaseAuth.instance.signInWithCredential(credential);
      final User? user = userCred.user;

      final String displayName =
          (user?.displayName ?? account.displayName ?? '').trim();
      final bool hasRestoredProfile = user != null
          ? await PlayerDatabaseService.instance.loadForSignedInUser(
              uid: user.uid,
              email: user.email,
              provider: 'google',
              displayName: displayName,
            )
          : false;

      return AuthResult(
        success: true,
        hasRestoredProfile: hasRestoredProfile,
        user: user,
      );
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) {
        return const AuthResult(success: false, cancelled: true);
      }
      return AuthResult(
        success: false,
        errorMessage: 'Google sign-in failed (${e.code.name}).',
      );
    } on FirebaseAuthException catch (e) {
      return AuthResult(
        success: false,
        errorMessage: e.message ?? 'Firebase authentication error (${e.code}).',
      );
    } catch (e) {
      return AuthResult(
        success: false,
        errorMessage: 'Google login error: $e',
      );
    }
  }

  Future<AuthResult> signInWithFacebook() async {
    try {
      final LoginResult fbResult = await FacebookAuth.instance.login(
        permissions: ['email', 'public_profile'],
      );

      if (fbResult.status == LoginStatus.cancelled) {
        return const AuthResult(success: false, cancelled: true);
      }
      if (fbResult.status != LoginStatus.success ||
          fbResult.accessToken == null) {
        return AuthResult(
          success: false,
          errorMessage:
              fbResult.message ?? 'Facebook sign-in failed. Try again.',
        );
      }

      final OAuthCredential credential = FacebookAuthProvider.credential(
        fbResult.accessToken!.tokenString,
      );
      final UserCredential userCred =
          await FirebaseAuth.instance.signInWithCredential(credential);
      final User? user = userCred.user;

      final String displayName = (user?.displayName ?? '').trim();
      final bool hasRestoredProfile = user != null
          ? await PlayerDatabaseService.instance.loadForSignedInUser(
              uid: user.uid,
              email: user.email,
              provider: 'facebook',
              displayName: displayName,
            )
          : false;

      return AuthResult(
        success: true,
        hasRestoredProfile: hasRestoredProfile,
        user: user,
      );
    } on FirebaseAuthException catch (e) {
      return AuthResult(
        success: false,
        errorMessage: e.message ?? 'Firebase authentication error (${e.code}).',
      );
    } catch (e) {
      return AuthResult(
        success: false,
        errorMessage: 'Facebook login error: $e',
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
      await FacebookAuth.instance.logOut();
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
