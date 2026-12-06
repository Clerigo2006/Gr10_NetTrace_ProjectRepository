import 'package:flutter/material.dart';
import 'package:nettrace_development/services/auth_service.dart';
import 'package:nettrace_development/services/player_database_service.dart';
import 'package:nettrace_development/state/app_state.dart';
import 'package:nettrace_development/widget/animated_background.dart';
import 'package:nettrace_development/widget/cyber_button.dart';
import 'package:nettrace_development/widget/nettrace_branding.dart';
import 'package:nettrace_development/widget/game_transitions.dart';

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
    return Scaffold(
      backgroundColor: Colors.black,
      body: NetTraceBackground(
        showScrim: true,
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const Flexible(
                    flex: 5,
                    child: GameEntrance(
                      from: Offset(-26, 0),
                      child: NetTraceBranding.stacked(),
                    ),
                  ),

                  const SizedBox(width: 20),

                  Flexible(
                    flex: 5,
                    child: GameEntrance(
                      from: const Offset(24, 10),
                      order: 1,
                      child: Container(
                        constraints: const BoxConstraints(maxWidth: 340),
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: const Color(0xD90B1220),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: const Color(0xFF334155),
                            width: 1.3,
                          ),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x66000000),
                              blurRadius: 20,
                              offset: Offset(0, 8),
                            ),
                          ],
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Text(
                                  'SIGN UP | SIGN IN',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontFamily: 'Silkscreen',
                                    color: Colors.white,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.8,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Container(
                                  width: 64,
                                  height: 3,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF38BDF8),
                                    borderRadius: BorderRadius.circular(2),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 18),

                            GameEntrance(
                              from: const Offset(12, 0),
                              order: 2,
                              child: CyberButton(
                                label: _activeProvider == 'google'
                                    ? 'CONNECTING...'
                                    : 'CONTINUE WITH GOOGLE',
                                variant: PixelButtonVariant.primary,
                                badgeText: 'G',
                                width: double.infinity,
                                onTap: _activeProvider != null
                                    ? null
                                    : () => _handleSocialSignIn(
                                        'google',
                                        AuthService.instance.signInWithGoogle,
                                      ),
                              ),
                            ),
                            if (AuthService.supportsGitHub) ...[
                              const SizedBox(height: 12),

                              GameEntrance(
                                from: const Offset(12, 0),
                                order: 3,
                                child: CyberButton(
                                  label: _activeProvider == 'github'
                                      ? 'CONNECTING...'
                                      : 'CONTINUE WITH GITHUB',
                                  badgeText: 'GH',
                                  width: double.infinity,
                                  onTap: _activeProvider != null
                                      ? null
                                      : () => _handleSocialSignIn(
                                          'github',
                                          AuthService.instance.signInWithGitHub,
                                        ),
                                ),
                              ),
                            ],
                            const SizedBox(height: 12),

                            GameEntrance(
                              from: const Offset(12, 0),
                              order: 4,
                              child: CyberButton(
                                label: 'PLAY OFFLINE',
                                variant: PixelButtonVariant.secondary,
                                width: double.infinity,
                                onTap: _activeProvider != null
                                    ? null
                                    : () async {
                                        setState(
                                          () => _activeProvider = 'offline',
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
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
