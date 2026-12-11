import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:nettrace_development/services/app_config_service.dart';
import 'package:nettrace_development/services/auth_service.dart';
import 'package:nettrace_development/services/game_updates_service.dart';
import 'package:nettrace_development/services/player_database_service.dart';
import 'package:nettrace_development/state/app_state.dart';
import 'package:nettrace_development/widget/animated_background.dart';
import 'package:nettrace_development/widget/cyber_button.dart';
import 'package:nettrace_development/widget/nettrace_branding.dart';
import 'package:nettrace_development/widget/nettrace_theme.dart';
import 'package:nettrace_development/widget/game_pressable.dart';
import 'package:nettrace_development/widget/game_transitions.dart';
import 'package:nettrace_development/widget/top_bar_modals.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  String? _activeProvider;
  bool _acceptedTerms = false;
  AppRuntimeConfig _runtimeConfig = AppConfigService.instance.config;

  @override
  void initState() {
    super.initState();
    AppConfigService.instance.addListener(_onConfigChanged);
    if (Firebase.apps.isNotEmpty) {
      unawaited(AppConfigService.instance.fetch());
    }
  }

  @override
  void dispose() {
    AppConfigService.instance.removeListener(_onConfigChanged);
    super.dispose();
  }

  void _onConfigChanged() {
    if (!mounted) return;
    setState(() => _runtimeConfig = AppConfigService.instance.config);
  }

  Future<void> _handleSocialSignIn(
    String provider,
    Future<AuthResult> Function() signInFn,
  ) async {
    if (_activeProvider != null || !_acceptedTerms) return;
    NetTraceAppState.instance.recordTermsAccepted(
      version: _runtimeConfig.requiredTermsVersion,
      ageConfirmed14Plus: true,
    );
    setState(() => _activeProvider = provider);
    late final AuthResult result;
    try {
      result = await signInFn();
    } catch (_) {
      result = const AuthResult(
        success: false,
        errorMessage: 'Could not finish signing in. Try again.',
      );
    }
    if (!mounted) return;
    setState(() => _activeProvider = null);

    if (result.success) {
      if (result.hasRestoredProfile) {
        Navigator.of(context)
            .pushNamedAndRemoveUntil('/main-menu', (route) => false);
      } else {
        Navigator.of(context).pushNamed('/account-setup');
      }
      return;
    }

    if (!result.cancelled && result.errorMessage != null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(result.errorMessage!)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.of(context).size;
    final compact = screen.width < 680;

    return Scaffold(
      backgroundColor: Colors.black,
      resizeToAvoidBottomInset: false,
      body: NetTraceBackground(
        showScrim: true,
        child: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0x22070D18),
                Color(0x55070D18),
                Color(0xE6070D18),
              ],
              stops: [0.0, 0.55, 1.0],
            ),
          ),
          child: SafeArea(
            child: Stack(
              children: [
                // Top-left version chip
                Positioned(
                  left: 14,
                  top: 10,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const CustomPaint(
                        painter: PixelChamferPainter(
                          fillColor: Color(0xDD141C2E),
                          borderColor: NetTraceColors.slate,
                          notchSize: 2,
                          borderWidth: 1.5,
                        ),
                        child: Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          child: Text(
                            'Version ${AppReleaseInfo.currentVersion}',
                            style: TextStyle(
                              fontFamily: 'Silkscreen',
                              color: NetTraceColors.body,
                              fontSize: 9,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                      if (_runtimeConfig.maintenanceMode ||
                          _runtimeConfig.isUpdateRequired()) ...[
                        const SizedBox(height: 6),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 320),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xEE2B160B),
                              border: Border.all(
                                color: NetTraceColors.gold,
                                width: 1.5,
                              ),
                            ),
                            child: Text(
                              _runtimeConfig.maintenanceMode
                                  ? (_runtimeConfig.maintenanceMessage.isNotEmpty
                                        ? _runtimeConfig.maintenanceMessage
                                        : 'Server maintenance is active. Offline play is paused.')
                                  : 'Update required: minimum version is ${_runtimeConfig.minSupportedVersion}.',
                              style: const TextStyle(
                                color: Color(0xFFFDE68A),
                                fontSize: 10.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),

                // Top-right vertical utility icons (Help, Settings, Repair)
                Positioned(
                  right: 14,
                  top: 10,
                  child: GameEntrance(
                    from: const Offset(16, 0),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _LoginCornerAction(
                          icon: Icons.help_outline,
                          label: 'Help',
                          onTap: () => showTermsAndConditionsModal(context),
                        ),
                        const SizedBox(height: 10),
                        _LoginCornerAction(
                          icon: Icons.settings_outlined,
                          label: 'Settings',
                          onTap: () => showSettingsModal(context),
                        ),
                        const SizedBox(height: 10),
                        _LoginCornerAction(
                          icon: Icons.build_outlined,
                          label: 'Repair',
                          onTap: () => showBackupRestoreModal(context),
                        ),
                      ],
                    ),
                  ),
                ),

                // Center-bottom branding + horizontal sign-in bar + agreement footer
                Align(
                  alignment: Alignment.bottomCenter,
                  child: SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(
                      18,
                      48,
                      compact ? 72 : 84,
                      14,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const GameEntrance(
                          from: Offset(0, -14),
                          child: NetTraceBranding.stacked(),
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'SIGN UP | SIGN IN',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: 'Silkscreen',
                            color: NetTraceColors.muted,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.2,
                          ),
                        ),
                        const SizedBox(height: 10),
                        GameEntrance(
                          from: const Offset(0, 16),
                          order: 1,
                          child: Wrap(
                            spacing: 12,
                            runSpacing: 10,
                            alignment: WrapAlignment.center,
                            children: [
                              _LoginProviderTile(
                                label: _activeProvider == 'google'
                                    ? 'CONNECTING...'
                                    : 'CONTINUE WITH GOOGLE',
                                badgeText: 'G',
                                badgeFillColor: Colors.white,
                                badgeTextColor: const Color(0xFF1D4ED8),
                                width: compact ? 220 : 210,
                                onTap: (!_acceptedTerms || _activeProvider != null)
                                    ? null
                                    : () => _handleSocialSignIn(
                                        'google',
                                        AuthService.instance.signInWithGoogle,
                                      ),
                              ),
                              if (AuthService.supportsGitHub)
                                _LoginProviderTile(
                                  label: _activeProvider == 'github'
                                      ? 'CONNECTING...'
                                      : 'CONTINUE WITH GITHUB',
                                  badgeText: 'GH',
                                  badgeFillColor: const Color(0xFFF8FAFC),
                                  badgeTextColor: const Color(0xFF090E1A),
                                  width: compact ? 220 : 210,
                                  onTap: (!_acceptedTerms || _activeProvider != null)
                                      ? null
                                      : () => _handleSocialSignIn(
                                          'github',
                                          AuthService.instance.signInWithGitHub,
                                        ),
                                ),
                              _LoginProviderTile(
                                label: 'PLAY OFFLINE',
                                icon: Icons.offline_bolt_outlined,
                                primary: true,
                                badgeFillColor: NetTraceColors.gold,
                                badgeTextColor: const Color(0xFF090E1A),
                                width: compact ? 220 : 184,
                                onTap: (!_acceptedTerms ||
                                        _activeProvider != null ||
                                        _runtimeConfig.maintenanceMode ||
                                        _runtimeConfig.isUpdateRequired())
                                    ? null
                                    : () async {
                                        setState(
                                          () => _activeProvider = 'offline',
                                        );
                                        NetTraceAppState.instance
                                            .recordTermsAccepted(
                                              version: _runtimeConfig
                                                  .requiredTermsVersion,
                                              ageConfirmed14Plus: true,
                                            );
                                        NetTraceAppState.instance
                                            .signInAsGuest();
                                        await PlayerDatabaseService.instance
                                            .loadGuestState();
                                        if (!context.mounted) return;
                                        Navigator.of(context)
                                            .pushNamedAndRemoveUntil(
                                              '/main-menu',
                                              (route) => false,
                                            );
                                      },
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          alignment: WrapAlignment.center,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            GestureDetector(
                              key: const Key('login_terms_checkbox'),
                              behavior: HitTestBehavior.opaque,
                              onTap: _activeProvider != null
                                  ? null
                                  : () => setState(
                                      () => _acceptedTerms = !_acceptedTerms,
                                    ),
                              child: Padding(
                                padding: const EdgeInsets.all(3),
                                child: Container(
                                  width: 12,
                                  height: 12,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: _acceptedTerms
                                        ? NetTraceColors.success
                                        : const Color(0xFF0F182B),
                                    borderRadius: BorderRadius.circular(2),
                                    border: Border.all(
                                      color: _acceptedTerms
                                          ? NetTraceColors.success
                                          : NetTraceColors.gold,
                                      width: 1.2,
                                    ),
                                  ),
                                  child: _acceptedTerms
                                      ? const Icon(
                                          Icons.check,
                                          size: 9,
                                          color: Color(0xFF090E1A),
                                        )
                                      : null,
                                ),
                              ),
                            ),
                            GestureDetector(
                              onTap: _activeProvider != null
                                  ? null
                                  : () => setState(
                                      () => _acceptedTerms = !_acceptedTerms,
                                    ),
                              child: const Text(
                                'I am 14+ and agree to the',
                                style: TextStyle(
                                  color: NetTraceColors.body,
                                  fontSize: 11,
                                ),
                              ),
                            ),
                            GestureDetector(
                              onTap: () => showTermsAndConditionsModal(context),
                              child: const Padding(
                                padding: EdgeInsets.symmetric(vertical: 2),
                                child: Text(
                                  'TERMS & CONDITIONS',
                                  style: TextStyle(
                                    fontFamily: 'Silkscreen',
                                    color: NetTraceColors.cyan,
                                    fontSize: 9.5,
                                    decoration: TextDecoration.underline,
                                    decorationColor: NetTraceColors.cyan,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LoginCornerAction extends StatelessWidget {
  const _LoginCornerAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GamePressable(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CustomPaint(
            painter: const PixelChamferPainter(
              fillColor: Color(0xDD141C2E),
              borderColor: NetTraceColors.slate,
              notchSize: 3,
              borderWidth: 2,
            ),
            child: SizedBox(
              width: 38,
              height: 36,
              child: Icon(icon, color: NetTraceColors.cyan, size: 18),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(
              fontFamily: 'Silkscreen',
              color: Colors.white,
              fontSize: 8,
              fontWeight: FontWeight.w700,
              shadows: [Shadow(color: Colors.black, blurRadius: 4)],
            ),
          ),
        ],
      ),
    );
  }
}

/// Sign-in tile in the same navy, slate and gold style as [CyberButton].
/// [primary] marks the call-to-action tile with a gold outline.
class _LoginProviderTile extends StatelessWidget {
  const _LoginProviderTile({
    required this.label,
    required this.badgeFillColor,
    required this.badgeTextColor,
    required this.width,
    required this.onTap,
    this.badgeText,
    this.icon,
    this.primary = false,
  });

  final String label;
  final Color badgeFillColor;
  final Color badgeTextColor;
  final double width;
  final VoidCallback? onTap;
  final String? badgeText;
  final IconData? icon;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    final bool enabled = onTap != null;
    return GamePressable.builder(
      onTap: onTap,
      builder: (hovered, pressed) {
        final Color border = (primary || hovered || pressed)
            ? NetTraceColors.gold
            : NetTraceColors.slate;
        final Color fill = pressed
            ? NetTraceColors.gold
            : (primary ? NetTraceColors.amberFill : NetTraceColors.navy);
        final Color textColor = pressed ? NetTraceColors.panel : Colors.white;
        return Opacity(
          opacity: enabled ? 1.0 : 0.55,
          child: CustomPaint(
            painter: PixelChamferPainter(
              fillColor: fill,
              borderColor: border,
              notchSize: 4,
              borderWidth: 2,
            ),
            child: SizedBox(
              width: width,
              height: 44,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 24,
                      height: 24,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: badgeFillColor,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: badgeText != null
                          ? Text(
                              badgeText!,
                              style: TextStyle(
                                fontFamily: 'Silkscreen',
                                color: badgeTextColor,
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                              ),
                            )
                          : Icon(icon, color: badgeTextColor, size: 15),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'Silkscreen',
                          color: textColor,
                          fontSize: 9.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
