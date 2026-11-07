import 'package:flutter/material.dart';
import 'package:nettrace_development/widget/animated_background.dart';
import 'package:nettrace_development/widget/game_button.dart';
import 'package:nettrace_development/widget/input_field.dart';
import 'package:nettrace_development/widget/nettrace_branding.dart';

class AccountSetup extends StatefulWidget {
  const AccountSetup({super.key});

  @override
  State<AccountSetup> createState() => _AccountSetupState();
}

class _AccountSetupState extends State<AccountSetup> {
  late final TextEditingController _fullNameController;
  late final TextEditingController _nicknameController;

  @override
  void initState() {
    super.initState();
    _fullNameController = TextEditingController();
    _nicknameController = TextEditingController();
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _nicknameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      resizeToAvoidBottomInset: true,
      body: NetTraceBackground(
        showScrim: true,
        child: Stack(
          children: [
            // ── Form Content (Scrollable to prevent virtual keyboard overflow) ──
            SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  physics: const ClampingScrollPhysics(),
                  padding: const EdgeInsets.symmetric(
                    vertical: 16,
                    horizontal: 8,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      // ── Left Column: Branding ──
                      const Flexible(
                        flex: 5,
                        child: NetTraceBranding.stacked(),
                      ),

                      // ── Right Column: Account Setup Form ──
                      Flexible(
                        flex: 6,
                        child: Container(
                          constraints: const BoxConstraints(maxWidth: 380),
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Full Name Label
                              const Text(
                                'Full Name',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 0.6,
                                ),
                              ),
                              const SizedBox(height: 6),

                              // Full Name Input Field
                              NetTraceInputField(
                                controller: _fullNameController,
                                hintText: 'First Name M. Lastname',
                              ),
                              const SizedBox(height: 16),

                              // Nickname Label
                              const Text(
                                'Nickname',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 0.6,
                                ),
                              ),
                              const SizedBox(height: 6),

                              // Nickname Input Field
                              NetTraceInputField(
                                controller: _nicknameController,
                                hintText: 'Enter nickname',
                              ),
                              const SizedBox(height: 4),

                              // Helper Text
                              const Text(
                                'at least 8 character.',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w400,
                                ),
                              ),
                              const SizedBox(height: 18),

                              // Submit Button (aligned with right edge)
                              Align(
                                alignment: Alignment.centerRight,
                                child: GameButton(
                                  defaultAsset:
                                      'assets/buttons_icon/submit_button/submit_button.png',
                                  width: 230,
                                  onTap: () {
                                    Navigator.of(context).pushNamed(
                                      '/login/accSetp/mainMenu',
                                    );
                                  },
                                ),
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

            // ── Top-Left Back Button (fixed overlay) ──
            SafeArea(
              child: Align(
                alignment: Alignment.topLeft,
                child: Padding(
                  padding: const EdgeInsets.only(left: 16, top: 12),
                  child: IconButton(
                    icon: const Icon(
                      Icons.arrow_back,
                      color: Colors.white,
                      size: 28,
                    ),
                    onPressed: () {
                      Navigator.of(context).maybePop();
                    },
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
