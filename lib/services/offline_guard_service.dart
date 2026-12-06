import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:nettrace_development/services/activity_log_service.dart';
import 'package:nettrace_development/services/auth_service.dart';
import 'package:nettrace_development/state/app_state.dart';

/// Monitors internet connectivity for Google-authenticated sessions and signs
/// the player out with a clear notification when offline.
class OfflineGuardService {
  OfflineGuardService._();

  static final OfflineGuardService instance = OfflineGuardService._();

  static const Duration checkInterval = Duration(seconds: 10);

  Future<bool> Function() _connectivityProbe = _defaultConnectivityProbe;
  bool Function() _isGoogleConnected =
      () => AuthService.instance.isGoogleConnected;
  Future<void> Function() _signOutHandler =
      () => AuthService.instance.signOutOfflineSafe();

  bool _checking = false;
  Timer? _timer;

  static Future<bool> _defaultConnectivityProbe() async {
    if (kIsWeb) return true;
    try {
      final result = await InternetAddress.lookup(
        'dns.google',
      ).timeout(const Duration(seconds: 3));
      return result.isNotEmpty && result.first.rawAddress.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  @visibleForTesting
  void configureForTesting({
    Future<bool> Function()? connectivityProbe,
    bool Function()? isGoogleConnected,
    Future<void> Function()? signOutHandler,
  }) {
    if (connectivityProbe != null) _connectivityProbe = connectivityProbe;
    if (isGoogleConnected != null) _isGoogleConnected = isGoogleConnected;
    if (signOutHandler != null) _signOutHandler = signOutHandler;
  }

  @visibleForTesting
  void resetForTesting() {
    stop();
    _connectivityProbe = _defaultConnectivityProbe;
    _isGoogleConnected = () => AuthService.instance.isGoogleConnected;
    _signOutHandler = () => AuthService.instance.signOutOfflineSafe();
    _checking = false;
  }

  void start({
    GlobalKey<NavigatorState>? navigatorKey,
    GlobalKey<ScaffoldMessengerState>? scaffoldMessengerKey,
  }) {
    if (_timer != null) return;
    if (!kIsWeb && Platform.environment.containsKey('FLUTTER_TEST')) {
      return;
    }
    _timer = Timer.periodic(checkInterval, (_) {
      unawaited(
        checkAndEnforce(
          navigatorKey: navigatorKey,
          scaffoldMessengerKey: scaffoldMessengerKey,
        ),
      );
    });
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
  }

  /// Checks connectivity when signed in with Google. Returns `true` if an
  /// offline auto-logout occurred.
  Future<bool> checkAndEnforce({
    GlobalKey<NavigatorState>? navigatorKey,
    GlobalKey<ScaffoldMessengerState>? scaffoldMessengerKey,
  }) async {
    if (_checking || NetTraceAppState.instance.isGuest) return false;
    if (!_isGoogleConnected()) return false;

    _checking = true;
    try {
      final online = await _connectivityProbe();
      if (online || NetTraceAppState.instance.isGuest || !_isGoogleConnected()) {
        return false;
      }

      const message =
          'You are not connected to the internet. Signed out of your Google account.';

      ActivityLogService.instance.recordAudit(
        action: 'auto_logout_offline',
        actor: 'google_session',
        target: 'connectivity',
        details: message,
      );
      ActivityLogService.instance.pushNotification(
        title: 'No internet connection',
        body: message,
        category: 'security',
      );

      await _signOutHandler();

      navigatorKey?.currentState?.pushNamedAndRemoveUntil(
        '/login',
        (route) => false,
      );
      final messenger = scaffoldMessengerKey?.currentState;
      if (messenger != null) {
        messenger
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(
              content: Text(message),
              duration: Duration(seconds: 5),
            ),
          );
      }
      return true;
    } finally {
      _checking = false;
    }
  }
}
