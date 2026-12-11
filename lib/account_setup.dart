import 'package:flutter/material.dart';
import 'package:nettrace_development/services/activity_log_service.dart';
import 'package:nettrace_development/services/player_database_service.dart';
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
  late final TextEditingController _ageController;

  String _selectedRole = NetTraceAppState.roleStudent;
  String? _fullNameError;
  String? _nicknameError;
  String? _ageError;

  @override
  void initState() {
    super.initState();
    final app = NetTraceAppState.instance;
    final name = app.fullName;
    _fullNameController = TextEditingController(
      text: name == 'Guest Student' ? '' : name,
    );
    _nicknameController = TextEditingController(
      text: app.nickname == 'GUEST' ? '' : app.nickname,
    );
    _ageController = TextEditingController(
      text: app.userAge != null ? '${app.userAge}' : '',
    );
    _selectedRole = app.accountRole;
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _nicknameController.dispose();
    _ageController.dispose();
    super.dispose();
  }

  void _handleSubmit() {
    final String fullName = _fullNameController.text.trim();
    final String nickname = _nicknameController.text.trim();
    final String rawAge = _ageController.text.trim();
    final int? parsedAge = int.tryParse(rawAge);

    String? fullNameErr;
    String? nicknameErr;
    String? ageErr;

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

    if (rawAge.isEmpty) {
      ageErr = 'Enter age (14+).';
    } else if (parsedAge == null || parsedAge < 1 || parsedAge > 120) {
      ageErr = 'Valid age required.';
    } else if (parsedAge < NetTraceAppState.minimumAgeYears) {
      ageErr = 'Must be 14 or older.';
    }

    setState(() {
      _fullNameError = fullNameErr;
      _nicknameError = nicknameErr;
      _ageError = ageErr;
    });

    if (fullNameErr == null && nicknameErr == null && ageErr == null) {
      FocusScope.of(context).unfocus();
      final app = NetTraceAppState.instance;
      app.setProfile(
        fullName: fullName,
        nickname: nickname,
        isGuest: false,
        accountRole: _selectedRole,
        userAge: parsedAge,
        ageConfirmed14Plus: true,
      );
      ActivityLogService.instance.recordAudit(
        action: 'account_setup',
        actor: PlayerDatabaseService.instance.activeUid ?? nickname,
        target: _selectedRole,
        details: 'Created $_selectedRole account (age $parsedAge, 14+ verified).',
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
                  child: Builder(
                    builder: (context) {
                      final narrow = MediaQuery.of(context).size.width < 600;
                      final card = GameEntrance(
                        from: const Offset(24, 10),
                        order: 1,
                        child: Container(
                          constraints: BoxConstraints(
                            maxWidth: narrow ? 420 : 396,
                          ),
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
                              const SizedBox(height: 12),

                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    flex: 3,
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        const Text(
                                          'NICKNAME',
                                          style: TextStyle(
                                            fontFamily: 'Silkscreen',
                                            color: Colors.white,
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700,
                                            letterSpacing: 0.6,
                                          ),
                                        ),
                                        const SizedBox(height: 6),
                                        NetTraceInputField(
                                          controller: _nicknameController,
                                          hintText: 'Enter nickname',
                                          textInputAction:
                                              TextInputAction.next,
                                          helperText: '3 to 16 chars.',
                                          errorText: _nicknameError,
                                          onChanged: (_) {
                                            if (_nicknameError != null) {
                                              setState(
                                                () => _nicknameError = null,
                                              );
                                            }
                                          },
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    flex: 2,
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        const Text(
                                          'AGE (14+)',
                                          style: TextStyle(
                                            fontFamily: 'Silkscreen',
                                            color: Colors.white,
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700,
                                            letterSpacing: 0.6,
                                          ),
                                        ),
                                        const SizedBox(height: 6),
                                        NetTraceInputField(
                                          key: const Key('account_age_field'),
                                          controller: _ageController,
                                          hintText: '14+',
                                          keyboardType: TextInputType.number,
                                          textInputAction:
                                              TextInputAction.done,
                                          helperText: 'Min age: 14.',
                                          errorText: _ageError,
                                          onChanged: (_) {
                                            if (_ageError != null) {
                                              setState(() => _ageError = null);
                                            }
                                          },
                                          onSubmitted: (_) => _handleSubmit(),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),

                              const Text(
                                'ACCOUNT TYPE',
                                style: TextStyle(
                                  fontFamily: 'Silkscreen',
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.6,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Row(
                                children: [
                                  Expanded(
                                    child: _RoleChoiceTile(
                                      key: const Key('role_student_chip'),
                                      label: 'STUDENT',
                                      selected: _selectedRole ==
                                          NetTraceAppState.roleStudent,
                                      accent: const Color(0xFFF3A833),
                                      onTap: () => setState(
                                        () => _selectedRole =
                                            NetTraceAppState.roleStudent,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: _RoleChoiceTile(
                                      key: const Key('role_instructor_chip'),
                                      label: 'INSTRUCTOR',
                                      selected: _selectedRole ==
                                          NetTraceAppState.roleInstructor,
                                      accent: const Color(0xFF38BDF8),
                                      onTap: () => setState(
                                        () => _selectedRole =
                                            NetTraceAppState.roleInstructor,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                _selectedRole == NetTraceAppState.roleInstructor
                                    ? 'Instructors get Instructor Mode to create classes and grade tasks.'
                                    : 'Students play Campaign, Sandbox, and join classes (no Instructor Mode).',
                                style: const TextStyle(
                                  color: Color(0xFF94A3B8),
                                  fontSize: 10.5,
                                ),
                              ),
                              const SizedBox(height: 14),

                              Align(
                                alignment: Alignment.centerRight,
                                child: GameButton(
                                  defaultAsset:
                                      'assets/buttons_icon/submit_button/submit_button.png',
                                  width: 200,
                                  height: 42,
                                  semanticLabel: 'Submit Profile',
                                  onTap: _handleSubmit,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );

                      if (narrow) {
                        return Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const SizedBox(height: 28),
                            const GameEntrance(
                              from: Offset(0, -14),
                              child: NetTraceBranding.horizontal(
                                iconSize: 40,
                                wordmarkHeight: 20,
                              ),
                            ),
                            const SizedBox(height: 14),
                            card,
                          ],
                        );
                      }

                      return Row(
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
                          Flexible(flex: 6, child: card),
                        ],
                      );
                    },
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

class _RoleChoiceTile extends StatelessWidget {
  const _RoleChoiceTile({
    super.key,
    required this.label,
    required this.selected,
    required this.accent,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GamePressable(
      onTap: onTap,
      child: CustomPaint(
        painter: PixelChamferPainter(
          fillColor: selected
              ? accent.withValues(alpha: 0.18)
              : const Color(0xFF141C2E),
          borderColor: selected ? accent : const Color(0xFF546082),
          notchSize: 3,
          borderWidth: 2,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                selected ? Icons.radio_button_checked : Icons.radio_button_off,
                size: 14,
                color: selected ? accent : const Color(0xFF94A3B8),
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'Silkscreen',
                    color: selected ? accent : const Color(0xFFCBD5E1),
                    fontSize: 10,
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
