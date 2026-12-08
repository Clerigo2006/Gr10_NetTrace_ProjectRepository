import 'package:flutter/material.dart';
import 'package:nettrace_development/services/auth_service.dart';
import 'package:nettrace_development/services/player_database_service.dart';
import 'package:nettrace_development/state/app_state.dart';
import 'package:nettrace_development/widget/animated_background.dart';
import 'package:nettrace_development/widget/nettrace_branding.dart';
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

  Future<void> _handleSocialSignIn(
    String provider,
    Future<AuthResult> Function() signInFn,
  ) async {
    if (_activeProvider != null) return;
    NetTraceAppState.instance.recordTermsAccepted();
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
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xBA090E1A),
                      border: Border.all(
                        color: const Color(0xFF3B4D6B),
                        width: 1.3,
                      ),
                    ),
                    child: const Text(
                      'Version 1.0.0',
                      style: TextStyle(
                        fontFamily: 'Silkscreen',
                        color: Color(0xFFCBD5E1),
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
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
                            color: Color(0xFF94A3B8),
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
                                fillColor: const Color(0xFF1D4ED8),
                                borderColor: const Color(0xFF60A5FA),
                                textColor: Colors.white,
                                badgeFillColor: Colors.white,
                                badgeTextColor: const Color(0xFF1D4ED8),
                                width: compact ? 220 : 210,
                                onTap: _activeProvider != null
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
                                  fillColor: const Color(0xFFF8FAFC),
                                  borderColor: const Color(0xFF94A3B8),
                                  textColor: const Color(0xFF090E1A),
                                  badgeFillColor: const Color(0xFF090E1A),
                                  badgeTextColor: Colors.white,
                                  width: compact ? 220 : 210,
                                  onTap: _activeProvider != null
                                      ? null
                                      : () => _handleSocialSignIn(
                                          'github',
                                          AuthService.instance.signInWithGitHub,
                                        ),
                                ),
                              _LoginProviderTile(
                                label: 'PLAY OFFLINE',
                                icon: Icons.offline_bolt_outlined,
                                fillColor: const Color(0xFFF3A833),
                                borderColor: const Color(0xFFFDE68A),
                                textColor: const Color(0xFF090E1A),
                                badgeFillColor: const Color(0xFF090E1A),
                                badgeTextColor: const Color(0xFFF3A833),
                                width: compact ? 220 : 184,
                                onTap: _activeProvider != null
                                    ? null
                                    : () async {
                                        setState(
                                          () => _activeProvider = 'offline',
                                        );
                                        NetTraceAppState.instance
                                            .recordTermsAccepted();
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
                            Transform.rotate(
                              angle: 0.785398,
                              child: Container(
                                width: 8,
                                height: 8,
                                color: const Color(0xFF22C55E),
                              ),
                            ),
                            const Text(
                              'I have read and agree to the',
                              style: TextStyle(
                                color: Color(0xFFCBD5E1),
                                fontSize: 11,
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
                                    color: Color(0xFF38BDF8),
                                    fontSize: 9.5,
                                    decoration: TextDecoration.underline,
                                    decorationColor: Color(0xFF38BDF8),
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
          Container(
            width: 34,
            height: 34,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xBA090E1A),
              border: Border.all(color: const Color(0xFFCBD5E1), width: 1.5),
            ),
            child: Icon(icon, color: Colors.white, size: 18),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 9.5,
              fontWeight: FontWeight.w600,
              shadows: [Shadow(color: Colors.black, blurRadius: 4)],
            ),
          ),
        ],
      ),
    );
  }
}

class _LoginProviderTile extends StatelessWidget {
  const _LoginProviderTile({
    required this.label,
    required this.fillColor,
    required this.borderColor,
    required this.textColor,
    required this.badgeFillColor,
    required this.badgeTextColor,
    required this.width,
    required this.onTap,
    this.badgeText,
    this.icon,
  });

  final String label;
  final Color fillColor;
  final Color borderColor;
  final Color textColor;
  final Color badgeFillColor;
  final Color badgeTextColor;
  final double width;
  final VoidCallback? onTap;
  final String? badgeText;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return GamePressable(
      onTap: onTap,
      child: Opacity(
        opacity: onTap == null ? 0.65 : 1.0,
        child: Container(
          width: width,
          height: 44,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: fillColor,
            border: Border.all(color: borderColor, width: 1.6),
            boxShadow: const [
              BoxShadow(
                color: Color(0x88000000),
                blurRadius: 10,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 24,
                height: 24,
                alignment: Alignment.center,
                color: badgeFillColor,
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
    );
  }
}
