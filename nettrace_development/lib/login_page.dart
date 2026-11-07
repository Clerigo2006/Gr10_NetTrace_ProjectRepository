import 'package:flutter/material.dart';
import 'package:nettrace_development/widget/animated_background.dart';
import 'package:nettrace_development/widget/game_button.dart';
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
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // ── Left Column: Branding ──
                const Flexible(
                  flex: 5,
                  child: NetTraceBranding.stacked(),
                ),

                // ── Right Column: Sign Up / Sign In & Social Buttons ──
                Flexible(
                  flex: 5,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // Title with Underline
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          const Text(
                            'Sign Up | Sign In',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.8,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Container(
                            width: 140,
                            height: 1.5,
                            color: Colors.white70,
                          ),
                        ],
                      ),
                      const SizedBox(height: 28),

                      // Continue with Facebook Button
                      GameButton(
                        defaultAsset:
                            'assets/social_media/facebook_button.png',
                        width: 310,
                        onTap: () {
                          Navigator.of(context).pushNamed('/login/accSetp');
                        },
                      ),
                      const SizedBox(height: 16),

                      // Continue with Google Button
                      GameButton(
                        defaultAsset:
                            'assets/social_media/google_button.png',
                        width: 310,
                        onTap: () {
                          Navigator.of(context).pushNamed('/login/accSetp');
                        },
                      ),
                    ],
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
