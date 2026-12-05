import 'package:flutter/material.dart';
import 'package:nettrace_development/state/app_state.dart';
import 'package:nettrace_development/widget/animated_background.dart';
import 'package:nettrace_development/widget/cyber_button.dart';
import 'package:nettrace_development/widget/game_button.dart';
import 'package:nettrace_development/widget/input_field.dart';
import 'package:nettrace_development/widget/nettrace_branding.dart';
import 'package:nettrace_development/widget/game_transitions.dart';
import 'package:nettrace_development/widget/game_pressable.dart';

class AccountSetup extends StatefulWidget {
  const AccountSetup({super.key});

  @override
  State<AccountSetup> createState() => _AccountSetupState();
}

class _AccountSetupState extends State<AccountSetup> {
  late final TextEditingController _fullNameController;
  late final TextEditingController _nicknameController;

  String? _fullNameError;
  String? _nicknameError;

  @override
  void initState() {
    super.initState();
    final name = NetTraceAppState.instance.fullName;
    _fullNameController = TextEditingController(text: name == 'Guest Student' ? '' : name);
    _nicknameController = TextEditingController();
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _nicknameController.dispose();
    super.dispose();
  }

  void _handleSubmit() {
    final String fullName = _fullNameController.text.trim();
    final String nickname = _nicknameController.text.trim();

    String? fullNameErr;
    String? nicknameErr;

    if (fullName.isEmpty) {
      fullNameErr = 'Enter your full name.';
    } else if (fullName.length < 2) {
      fullNameErr = 'Use 2 or more characters.';
    }

    if (nickname.isEmpty) {
      nicknameErr = 'Enter a nickname.';
    } else if (nickname.length < 3 || nickname.length > 16) {
      nicknameErr = 'Use 3 to 16 characters.';
    }

    setState(() {
      _fullNameError = fullNameErr;
      _nicknameError = nicknameErr;
    });

    if (fullNameErr == null && nicknameErr == null) {
      FocusScope.of(context).unfocus();
      NetTraceAppState.instance.setProfile(
        fullName: fullName,
        nickname: nickname,
      );
      Navigator.of(context)
          .pushNamedAndRemoveUntil('/main-menu', (route) => false);
    }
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
            SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  physics: const ClampingScrollPhysics(),
                  padding: const EdgeInsets.symmetric(
                    vertical: 16,
                    horizontal: 20,
                  ),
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

                      const SizedBox(width: 16),

                      Flexible(
                        flex: 6,
                        child: GameEntrance(
                          from: const Offset(24, 10),
                          order: 1,
                          child: Container(
                            constraints: const BoxConstraints(maxWidth: 372),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 18,
                              vertical: 16,
                            ),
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
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'FULL NAME',
                                  style: TextStyle(
                                    fontFamily: 'Silkscreen',
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.6,
                                  ),
                                ),
                                const SizedBox(height: 6),

                                NetTraceInputField(
                                  controller: _fullNameController,
                                  hintText: 'First M. Last Name',
                                  textInputAction: TextInputAction.next,
                                  errorText: _fullNameError,
                                  onChanged: (_) {
                                    if (_fullNameError != null) {
                                      setState(() => _fullNameError = null);
                                    }
                                  },
                                ),
                                const SizedBox(height: 16),

                                const Text(
                                  'NICKNAME',
                                  style: TextStyle(
                                    fontFamily: 'Silkscreen',
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.6,
                                  ),
                                ),
                                const SizedBox(height: 6),

                                NetTraceInputField(
                                  controller: _nicknameController,
                                  hintText: 'Enter nickname',
                                  textInputAction: TextInputAction.done,
                                  helperText: '3 to 16 characters.',
                                  errorText: _nicknameError,
                                  onChanged: (_) {
                                    if (_nicknameError != null) {
                                      setState(() => _nicknameError = null);
                                    }
                                  },
                                  onSubmitted: (_) => _handleSubmit(),
                                ),
                                const SizedBox(height: 18),

                                Align(
                                  alignment: Alignment.centerRight,
                                  child: GameButton(
                                    defaultAsset: 'assets/buttons_icon/submit_button/submit_button.png',
                                    width: 200,
                                    height: 42,
                                    semanticLabel: 'Submit Profile',
                                    onTap: _handleSubmit,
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

            SafeArea(
              child: Align(
                alignment: Alignment.topLeft,
                child: Padding(
                  padding: const EdgeInsets.only(left: 16, top: 12),
                  child: GamePressable(
                    onTap: () => Navigator.of(context).maybePop(),
                    child: const CustomPaint(
                      painter: PixelChamferPainter(
                        fillColor: Color(0xFF141C2E),
                        borderColor: Color(0xFF546082),
                        notchSize: 3,
                        borderWidth: 2,
                      ),
                      child: Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 7,
                        ),
                        child: Text(
                          '< BACK',
                          style: TextStyle(
                            fontFamily: 'Silkscreen',
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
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
