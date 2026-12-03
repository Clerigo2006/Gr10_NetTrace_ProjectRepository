import 'package:flutter/material.dart';
import 'package:nettrace_development/state/app_state.dart';
import 'package:nettrace_development/widget/animated_background.dart';
import 'package:nettrace_development/widget/cyber_button.dart';
import 'package:nettrace_development/widget/nettrace_branding.dart';

class LoginPage extends StatelessWidget {
  const LoginPage({super.key});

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
                    child: NetTraceBranding.stacked(),
                  ),

                  const SizedBox(width: 20),

                  Flexible(
                    flex: 5,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 320),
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
                                width: 160,
                                height: 2,
                                color: const Color(0xFF546082),
                              ),
                            ],
                          ),
                          const SizedBox(height: 24),

                          CyberButton(
                            label: 'CONTINUE WITH GOOGLE',
                            variant: PixelButtonVariant.primary,
                            badgeText: 'G',
                            width: double.infinity,
                            onTap: () {
                              Navigator.of(context).pushNamed('/account-setup');
                            },
                          ),
                          const SizedBox(height: 12),

                          CyberButton(
                            label: 'CONTINUE WITH FACEBOOK',
                            badgeText: 'F',
                            width: double.infinity,
                            onTap: () {
                              Navigator.of(context).pushNamed('/account-setup');
                            },
                          ),
                          const SizedBox(height: 12),

                          CyberButton(
                            label: 'PLAY OFFLINE',
                            variant: PixelButtonVariant.secondary,
                            width: double.infinity,
                            onTap: () {
                              NetTraceAppState.instance.signInAsGuest();
                              Navigator.of(context).pushNamedAndRemoveUntil(
                                '/main-menu',
                                (route) => false,
                              );
                            },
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
      ),
    );
  }
}
