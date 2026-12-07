import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:nettrace_development/services/activity_log_service.dart';
import 'package:nettrace_development/services/auth_service.dart';
import 'package:nettrace_development/services/player_database_service.dart';
import 'package:nettrace_development/services/security_report_service.dart';
import 'package:nettrace_development/state/app_state.dart';
import 'package:nettrace_development/widget/cyber_button.dart';
import 'package:nettrace_development/widget/input_field.dart';
import 'package:nettrace_development/widget/game_transitions.dart';
import 'package:nettrace_development/widget/game_pressable.dart';
import 'package:nettrace_development/widget/virtual_thumbstick.dart';
import 'package:url_launcher/url_launcher.dart';

Future<void> showNoteModal(BuildContext context) {
  return showGameDialog<void>(
    context: context,
    barrierColor: Colors.black.withValues(alpha: 0.72),
    builder: (_) => const _NoteDialog(),
  );
}

Future<void> showProfileModal(BuildContext context) {
  return showGameDialog<void>(
    context: context,
    barrierColor: Colors.black.withValues(alpha: 0.72),
    builder: (_) => const _ProfileDialog(),
  );
}

Future<void> showSettingsModal(
  BuildContext context, {
  bool? guidedRouteEnabled,
  ValueChanged<bool>? onGuidedRouteChanged,
}) {
  return showGameDialog<void>(
    context: context,
    useSafeArea: false,
    barrierColor: Colors.black.withValues(alpha: 0.72),
    builder: (_) => _SettingsDialog(
      guidedRouteEnabled: guidedRouteEnabled,
      onGuidedRouteChanged: onGuidedRouteChanged,
    ),
  );
}

Future<void> showTouchControlTestModal(BuildContext context) {
  return showGameDialog<void>(
    context: context,
    barrierColor: Colors.black.withValues(alpha: 0.72),
    builder: (_) => const _TouchControlTestDialog(),
  );
}

Future<void> showNotificationsModal(BuildContext context) {
  return showGameDialog<void>(
    context: context,
    barrierColor: Colors.black.withValues(alpha: 0.72),
    builder: (_) => const _NotificationsDialog(),
  );
}

Future<void> showBackupRestoreModal(BuildContext context) {
  return showGameDialog<void>(
    context: context,
    barrierColor: Colors.black.withValues(alpha: 0.72),
    builder: (_) => const _BackupRestoreDialog(),
  );
}

Future<void> showTermsAndConditionsModal(BuildContext context) {
  return showGameDialog<void>(
    context: context,
    barrierColor: Colors.black.withValues(alpha: 0.72),
    builder: (_) => const _TermsAndConditionsDialog(),
  );
}

/// Shared stepped-corner modal shell sized for landscape screens.
class _PixelModalShell extends StatelessWidget {
  const _PixelModalShell({
    required this.title,
    required this.child,
    this.maxWidth = 520,
  });

  final String title;
  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    final Size screen = MediaQuery.of(context).size;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: maxWidth,
          maxHeight: (screen.height - 28).clamp(240.0, 440.0),
        ),
        child: CustomPaint(
          painter: const PixelChamferPainter(
            fillColor: Color(0xFF101726),
            borderColor: Color(0xFF546082),
            notchSize: 5,
            borderWidth: 2,
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontFamily: 'Silkscreen',
                        color: Color(0xFFF3A833),
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8,
                      ),
                    ),
                    GamePressable(
                      onTap: () => Navigator.of(context).pop(),
                      child: const CustomPaint(
                        painter: PixelChamferPainter(
                          fillColor: Color(0xFF141C2E),
                          borderColor: Color(0xFF546082),
                          notchSize: 2,
                          borderWidth: 1.5,
                        ),
                        child: Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          child: Text(
                            'X',
                            style: TextStyle(
                              fontFamily: 'Silkscreen',
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Container(height: 2, color: const Color(0xFF2B3550)),
                const SizedBox(height: 12),
                Flexible(child: child),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 1. NOTE MODAL (CCNA Reference + Editable Scratchpad)
// ---------------------------------------------------------------------------
class _NoteDialog extends StatefulWidget {
  const _NoteDialog();

  @override
  State<_NoteDialog> createState() => _NoteDialogState();
}

class _NoteDialogState extends State<_NoteDialog> {
  int _selectedTab = 0;
  late final TextEditingController _notesController;
  bool _savedFeedback = false;

  static const List<List<String>> _osiRows = [
    ['L7', 'Application', 'Data', 'HTTP, DNS, SSH, DHCP'],
    ['L6', 'Presentation', 'Data', 'TLS, JPEG, ASCII'],
    ['L5', 'Session', 'Data', 'RPC, NetBIOS'],
    ['L4', 'Transport', 'Segment', 'TCP (ports), UDP'],
    ['L3', 'Network', 'Packet', 'IPv4, IPv6, OSPF, ICMP'],
    ['L2', 'Data Link', 'Frame', 'Ethernet, VLAN, ARP, STP'],
    ['L1', 'Physical', 'Bits', 'UTP Cat6, Fiber, RJ-45'],
  ];

  static const List<List<String>> _subnetRows = [
    ['/24', '255.255.255.0', '254 hosts'],
    ['/25', '255.255.255.128', '126 hosts'],
    ['/26', '255.255.255.192', '62 hosts'],
    ['/27', '255.255.255.224', '30 hosts'],
    ['/28', '255.255.255.240', '14 hosts'],
    ['/29', '255.255.255.248', '6 hosts'],
    ['/30', '255.255.255.252', '2 hosts (P2P)'],
  ];

  @override
  void initState() {
    super.initState();
    _notesController = TextEditingController(
      text: NetTraceAppState.instance.scratchpadText,
    );
  }

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  void _saveNotes() {
    NetTraceAppState.instance.saveScratchpad(_notesController.text);
    setState(() => _savedFeedback = true);
  }

  @override
  Widget build(BuildContext context) {
    return _PixelModalShell(
      title: 'STUDY NOTES',
      maxWidth: 540,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: _TabToggle(
                  label: 'CCNA REFERENCE',
                  active: _selectedTab == 0,
                  onTap: () => setState(() => _selectedTab = 0),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _TabToggle(
                  label: 'SCRATCHPAD',
                  active: _selectedTab == 1,
                  onTap: () => setState(() => _selectedTab = 1),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Flexible(
            child: GameContentTransition(
              selection: _selectedTab,
              child: _selectedTab == 0
                  ? _buildReferenceSheet()
                  : _buildScratchpad(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReferenceSheet() {
    final unlocked = NetTraceAppState.instance.unlockedLessons;

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (unlocked.isNotEmpty) ...[
            const Text(
              'OROQUIETA FIELD LESSONS UNLOCKED',
              style: TextStyle(
                fontFamily: 'Silkscreen',
                color: Color(0xFF22C55E),
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            ...unlocked.map(
              (item) => Container(
                margin: const EdgeInsets.only(bottom: 5),
                padding: const EdgeInsets.all(8),
                color: const Color(0xFF141C2E),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      style: const TextStyle(
                        fontFamily: 'Silkscreen',
                        color: Color(0xFFF3A833),
                        fontSize: 9.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      item.summary,
                      style: const TextStyle(
                        color: Color(0xFFCBD5E1),
                        fontSize: 11,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
          ],
          const Text(
            'OSI MODEL',
            style: TextStyle(
              fontFamily: 'Silkscreen',
              color: Color(0xFF38E8FF),
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          ..._osiRows.map(
            (row) => Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                color: const Color(0xFF141C2E),
                child: Row(
                  children: [
                    SizedBox(
                      width: 30,
                      child: Text(
                        row[0],
                        style: const TextStyle(
                          fontFamily: 'Silkscreen',
                          color: Color(0xFFF3A833),
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    SizedBox(
                      width: 105,
                      child: Text(
                        row[1],
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    SizedBox(
                      width: 70,
                      child: Text(
                        row[2],
                        style: const TextStyle(
                          color: Color(0xFF94A3B8),
                          fontSize: 11,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        row[3],
                        style: const TextStyle(
                          color: Color(0xFFCBD5E1),
                          fontSize: 11,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'IPV4 SUBNET MASKS',
            style: TextStyle(
              fontFamily: 'Silkscreen',
              color: Color(0xFF38E8FF),
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          ..._subnetRows.map(
            (row) => Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                color: const Color(0xFF141C2E),
                child: Row(
                  children: [
                    SizedBox(
                      width: 44,
                      child: Text(
                        row[0],
                        style: const TextStyle(
                          fontFamily: 'Silkscreen',
                          color: Color(0xFFF3A833),
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    SizedBox(
                      width: 140,
                      child: Text(
                        row[1],
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        row[2],
                        style: const TextStyle(
                          color: Color(0xFFCBD5E1),
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildScratchpad() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Flexible(
          child: CustomPaint(
            painter: const PixelChamferPainter(
              fillColor: Color(0xFF141C2E),
              borderColor: Color(0xFF546082),
              notchSize: 4,
              borderWidth: 2,
            ),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: TextField(
                controller: _notesController,
                maxLines: 6,
                minLines: 4,
                onChanged: (_) {
                  if (_savedFeedback) {
                    setState(() => _savedFeedback = false);
                  }
                },
                cursorColor: const Color(0xFFF3A833),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  height: 1.4,
                ),
                decoration: const InputDecoration(
                  isCollapsed: true,
                  border: InputBorder.none,
                  hintText:
                      'Write IP plans, VLAN IDs, or router commands here...',
                  hintStyle: TextStyle(color: Color(0xFF64748B), fontSize: 12),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              _savedFeedback ? 'NOTES SAVED' : '',
              style: const TextStyle(
                fontFamily: 'Silkscreen',
                color: Color(0xFF38E8FF),
                fontSize: 10,
              ),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                CyberButton(
                  label: 'CLEAR',
                  width: 110,
                  height: 36,
                  variant: PixelButtonVariant.secondary,
                  showChevron: false,
                  onTap: () {
                    _notesController.clear();
                    NetTraceAppState.instance.saveScratchpad('');
                    setState(() => _savedFeedback = false);
                  },
                ),
                const SizedBox(width: 10),
                CyberButton(
                  label: 'SAVE NOTES',
                  width: 155,
                  height: 36,
                  variant: PixelButtonVariant.primary,
                  showChevron: false,
                  onTap: _saveNotes,
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }
}

class _TabToggle extends StatelessWidget {
  const _TabToggle({
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GamePressable(
      onTap: onTap,
      child: CustomPaint(
        painter: PixelChamferPainter(
          fillColor: active ? const Color(0xFF1E293B) : const Color(0xFF141C2E),
          borderColor: active
              ? const Color(0xFFF3A833)
              : const Color(0xFF546082),
          notchSize: 3,
          borderWidth: 2,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Silkscreen',
              color: active ? Colors.white : const Color(0xFF94A3B8),
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 2. PROFILE MODAL (Player Stats, Editable Name & Nickname, Sign Out)
// ---------------------------------------------------------------------------
class _ProfileDialog extends StatefulWidget {
  const _ProfileDialog();

  @override
  State<_ProfileDialog> createState() => _ProfileDialogState();
}

class _ProfileDialogState extends State<_ProfileDialog> {
  bool _linkingGitHub = false;
  bool _signingOut = false;
  String? _gitHubStatus;
  String? _signOutError;

  Future<void> _linkGitHub() async {
    setState(() => _linkingGitHub = true);
    final message = await AuthService.instance.linkGitHub();
    if (!mounted) return;
    setState(() {
      _linkingGitHub = false;
      _gitHubStatus = message;
    });
  }

  Future<void> _signOut() async {
    setState(() {
      _signingOut = true;
      _signOutError = null;
    });
    try {
      await AuthService.instance.signOut();
      if (!mounted) return;
      Navigator.of(context).pushNamedAndRemoveUntil('/login', (route) => false);
    } catch (error, stackTrace) {
      debugPrint('Could not sign out: $error\n$stackTrace');
      if (!mounted) return;
      setState(() {
        _signingOut = false;
        _signOutError = 'Could not sign out. Check your connection and retry.';
      });
    }
  }

  Future<void> _openSecurityPrivacy() => showGameDialog<void>(
    context: context,
    barrierColor: Colors.black.withValues(alpha: 0.72),
    builder: (_) => const _SecurityPrivacyDialog(),
  );

  late final TextEditingController _fullNameController;
  late final TextEditingController _nicknameController;
  String? _fullNameError;
  String? _nicknameError;

  @override
  void initState() {
    super.initState();
    final state = NetTraceAppState.instance;
    _fullNameController = TextEditingController(text: state.fullName);
    _nicknameController = TextEditingController(text: state.nickname);
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _nicknameController.dispose();
    super.dispose();
  }

  void _saveProfile() {
    final String fullName = _fullNameController.text.trim();
    final String nickname = _nicknameController.text.trim();

    String? nameErr;
    String? nickErr;

    if (fullName.length < 2) {
      nameErr = 'Use 2 or more characters.';
    }
    if (nickname.length < 3 || nickname.length > 16) {
      nickErr = 'Use 3 to 16 characters.';
    }

    setState(() {
      _fullNameError = nameErr;
      _nicknameError = nickErr;
    });

    if (nameErr == null && nickErr == null) {
      final state = NetTraceAppState.instance;
      state.setProfile(
        fullName: fullName,
        nickname: nickname,
        isGuest: state.isGuest,
      );
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = NetTraceAppState.instance;

    return _PixelModalShell(
      title: 'PLAYER PROFILE',
      maxWidth: 480,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: _StatBox(
                    label: 'RANK',
                    value: state.highestCompletedChapters >= 6
                        ? 'CCNA TECH'
                        : (state.highestCompletedChapters >= 3
                              ? 'JR ADMIN'
                              : 'TRAINEE'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _StatBox(
                    label: 'CHAPTERS',
                    value: '${state.highestCompletedChapters} / 6',
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _StatBox(
                    label: 'SESSION',
                    value: state.isGuest ? 'OFFLINE' : 'SIGNED IN',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            const Text(
              'FULL NAME',
              style: TextStyle(
                fontFamily: 'Silkscreen',
                color: Colors.white,
                fontSize: 10,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 5),
            NetTraceInputField(
              controller: _fullNameController,
              hintText: 'First M. Last Name',
              height: 40,
              errorText: _fullNameError,
              onChanged: (_) {
                if (_fullNameError != null) {
                  setState(() => _fullNameError = null);
                }
              },
            ),
            const SizedBox(height: 12),
            const Text(
              'NICKNAME',
              style: TextStyle(
                fontFamily: 'Silkscreen',
                color: Colors.white,
                fontSize: 10,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 5),
            NetTraceInputField(
              controller: _nicknameController,
              hintText: '3 to 16 characters',
              height: 40,
              errorText: _nicknameError,
              onChanged: (_) {
                if (_nicknameError != null) {
                  setState(() => _nicknameError = null);
                }
              },
            ),
            const SizedBox(height: 16),
            if (AuthService.instance.canLinkGitHub) ...[
              if (!AuthService.instance.hasLinkedGitHub)
                CyberButton(
                  label: _linkingGitHub ? 'CONNECTING...' : 'LINK GITHUB',
                  onTap: _linkingGitHub ? null : _linkGitHub,
                ),
              if (_gitHubStatus != null || AuthService.instance.hasLinkedGitHub)
                Text(_gitHubStatus ?? 'GitHub is linked to your NetTrace account.'),
              const SizedBox(height: 12),
            ],
            CyberButton(
              label: 'SECURITY & PRIVACY',
              onTap: _signingOut ? null : _openSecurityPrivacy,
            ),
            if (_signOutError != null) ...[
              const SizedBox(height: 8),
              Text(
                _signOutError!,
                style: const TextStyle(color: Color(0xFFFCA5A5)),
              ),
            ],
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                CyberButton(
                  label: 'SIGN OUT',
                  width: 140,
                  height: 38,
                  variant: PixelButtonVariant.secondary,
                  showChevron: false,
                  onTap: _linkingGitHub || _signingOut ? null : _signOut,
                ),
                CyberButton(
                  label: 'SAVE PROFILE',
                  width: 175,
                  height: 38,
                  variant: PixelButtonVariant.primary,
                  showChevron: false,
                  onTap: _saveProfile,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SecurityPrivacyDialog extends StatefulWidget {
  const _SecurityPrivacyDialog();

  @override
  State<_SecurityPrivacyDialog> createState() => _SecurityPrivacyDialogState();
}

class _SecurityPrivacyDialogState extends State<_SecurityPrivacyDialog> {
  final TextEditingController _detailsController = TextEditingController();
  String _category = SecurityReportService.categories.keys.first;
  bool _submitting = false;
  bool _submitted = false;
  String? _error;

  Future<void> _openCredentialSettings(Uri uri) async {
    try {
      if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
        throw StateError('No browser opened the provider settings.');
      }
    } catch (error, stackTrace) {
      debugPrint('Could not open provider security settings: $error\n$stackTrace');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Open your provider account security settings in a browser.'),
        ),
      );
    }
  }

  @override
  void dispose() {
    _detailsController.dispose();
    super.dispose();
  }

  Future<void> _submitReport() async {
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      await SecurityReportService.instance.submit(
        category: _category,
        details: _detailsController.text,
      );
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _submitted = true;
        _detailsController.clear();
      });
    } catch (error, stackTrace) {
      debugPrint('Security report submission failed: $error\n$stackTrace');
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _error = error is ArgumentError
            ? 'Enter 20 to 2,000 characters with details about the issue.'
            : error is StateError
            ? 'Sign in to send a security report.'
            : 'Could not send the report. Check your connection and retry.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final signedIn = !NetTraceAppState.instance.isGuest;
    return _PixelModalShell(
      title: 'SECURITY & PRIVACY',
      maxWidth: 520,
      child: ListView(
        children: [
          const Text(
            'ACCOUNT AND GAME DATA',
            style: TextStyle(
              fontFamily: 'Silkscreen',
              color: Color(0xFFF3A833),
              fontSize: 10,
            ),
          ),
          const SizedBox(height: 5),
          const Text(
            'Guest progress stays on this device. Signed-in progress syncs to your NetTrace account. NetTrace does not store your Google or GitHub password. Reset provider credentials with Google or GitHub.',
            style: TextStyle(color: Color(0xFFCBD5E1), height: 1.35),
          ),
          Wrap(
            spacing: 8,
            children: [
              TextButton(
                onPressed: () => _openCredentialSettings(
                  Uri.parse('https://myaccount.google.com/security'),
                ),
                child: const Text('Google account security'),
              ),
              TextButton(
                onPressed: () => _openCredentialSettings(
                  Uri.parse('https://github.com/settings/security'),
                ),
                child: const Text('GitHub account security'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Text(
            'CLASSROOM SAFETY',
            style: TextStyle(
              fontFamily: 'Silkscreen',
              color: Color(0xFFF3A833),
              fontSize: 10,
            ),
          ),
          const SizedBox(height: 5),
          const Text(
            'Class owners can manage classroom access and review submissions. Do not enter real network passwords, private keys, or personal account credentials in classroom answers or the study scratchpad.',
            style: TextStyle(color: Color(0xFFCBD5E1), height: 1.35),
          ),
          const SizedBox(height: 14),
          const Divider(color: Color(0xFF2B3550)),
          const SizedBox(height: 8),
          const Text(
            'REPORT A SECURITY ISSUE',
            style: TextStyle(
              fontFamily: 'Silkscreen',
              color: Color(0xFFF3A833),
              fontSize: 10,
            ),
          ),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            initialValue: _category,
            decoration: const InputDecoration(labelText: 'Issue type'),
            items: SecurityReportService.categories.entries
                .map(
                  (entry) => DropdownMenuItem(
                    value: entry.key,
                    child: Text(entry.value),
                  ),
                )
                .toList(growable: false),
            onChanged: _submitting || _submitted
                ? null
                : (value) {
                    if (value != null) setState(() => _category = value);
                  },
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _detailsController,
            enabled: signedIn && !_submitting && !_submitted,
            minLines: 3,
            maxLines: 5,
            maxLength: 2000,
            decoration: const InputDecoration(
              labelText: 'Describe the issue',
              hintText: 'Include steps to reproduce. Do not include passwords.',
              alignLabelWithHint: true,
            ),
          ),
          if (!signedIn)
            const Text(
              'Sign in to submit a report.',
              style: TextStyle(color: Color(0xFFCBD5E1)),
            ),
          if (_error != null)
            Text(_error!, style: const TextStyle(color: Color(0xFFFCA5A5))),
          if (_submitted)
            const Text(
              'Report sent. Thank you for helping protect NetTrace.',
              style: TextStyle(color: Color(0xFF86EFAC)),
            ),
          const SizedBox(height: 8),
          FilledButton(
            onPressed: !signedIn || _submitting || _submitted
                ? null
                : _submitReport,
            child: Text(
              _submitting
                  ? 'Sendingâ€¦'
                  : _submitted
                  ? 'Report sent'
                  : 'Send report',
            ),
          ),
          const SizedBox(height: 14),
          const Divider(color: Color(0xFF2B3550)),
          const SizedBox(height: 8),
          const Text(
            'RECENT ACTIVITY LOG',
            style: TextStyle(
              fontFamily: 'Silkscreen',
              color: Color(0xFFF3A833),
              fontSize: 10,
            ),
          ),
          const SizedBox(height: 6),
          ListenableBuilder(
            listenable: ActivityLogService.instance,
            builder: (context, _) {
              final logs = ActivityLogService.instance.auditLogs;
              if (logs.isEmpty) {
                return const Text(
                  'No account security events recorded yet.',
                  style: TextStyle(color: Color(0xFF94A3B8), fontSize: 12),
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final entry in logs.take(8))
                    Container(
                      margin: const EdgeInsets.only(bottom: 6),
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: const Color(0xFF090E1A),
                        border: Border.all(color: const Color(0xFF2B3B56)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            entry.action.toUpperCase(),
                            style: const TextStyle(
                              fontFamily: 'Silkscreen',
                              color: Color(0xFF38BDF8),
                              fontSize: 9,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            entry.details,
                            style: const TextStyle(
                              color: Color(0xFFCBD5E1),
                              fontSize: 11.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _StatBox extends StatelessWidget {
  const _StatBox({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFF141C2E),
        border: Border.all(color: const Color(0xFF2B3550), width: 1.5),
      ),
      child: Column(
        children: [
          Text(
            label,
            style: const TextStyle(
              fontFamily: 'Silkscreen',
              color: Color(0xFF94A3B8),
              fontSize: 9,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              fontFamily: 'Silkscreen',
              color: Color(0xFF38E8FF),
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 3. SETTINGS MODAL (Master Volume, SFX Volume, Motion Toggle, Log Out)
// ---------------------------------------------------------------------------
enum _SettingsCategory { all, controls, audio, video, account }

class _SettingsDialog extends StatefulWidget {
  const _SettingsDialog({
    this.guidedRouteEnabled,
    this.onGuidedRouteChanged,
  });

  final bool? guidedRouteEnabled;
  final ValueChanged<bool>? onGuidedRouteChanged;

  @override
  State<_SettingsDialog> createState() => _SettingsDialogState();
}

class _SettingsDialogState extends State<_SettingsDialog> {
  _SettingsCategory _category = _SettingsCategory.all;

  bool _showSection(_SettingsCategory section) =>
      _category == _SettingsCategory.all || _category == section;

  @override
  Widget build(BuildContext context) {
    final state = NetTraceAppState.instance;
    final screen = MediaQuery.of(context).size;
    final railWidth = screen.width < 520 ? 124.0 : 164.0;

    return Dialog.fullscreen(
      backgroundColor: const Color(0xFF0D1526),
      child: SafeArea(
        maintainBottomViewPadding: true,
        child: Container(
          decoration: const BoxDecoration(color: Color(0xFF0D1526)),
          child: Column(
            children: [
              // Top header bar (Minecraft Bedrock style)
              Container(
                height: 44,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                decoration: const BoxDecoration(
                  color: Color(0xFF13203A),
                  border: Border(
                    bottom: BorderSide(color: Color(0xFF2B3B56), width: 2),
                  ),
                ),
                child: Row(
                  children: [
                    GamePressable(
                      onTap: () => Navigator.of(context).pop(),
                      child: Container(
                        width: 32,
                        height: 30,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: const Color(0xFF0B1220),
                          border: Border.all(
                            color: const Color(0xFF3B4D6B),
                            width: 1.5,
                          ),
                        ),
                        child: const Icon(
                          Icons.chevron_left,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                    ),
                    const Expanded(
                      child: Center(
                        child: Text(
                          'SETTINGS',
                          style: TextStyle(
                            fontFamily: 'Silkscreen',
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.0,
                          ),
                        ),
                      ),
                    ),
                    GamePressable(
                      onTap: () => Navigator.of(context).pop(),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF1A4D2E),
                          border: Border.all(
                            color: const Color(0xFF22C55E),
                            width: 1.5,
                          ),
                        ),
                        child: const Text(
                          'DONE',
                          style: TextStyle(
                            fontFamily: 'Silkscreen',
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              // Two-column Minecraft Bedrock layout (Flex keeps Row ancestor queries scoped to setting rows)
              Expanded(
                child: Flex(
                  direction: Axis.horizontal,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      width: railWidth,
                      decoration: const BoxDecoration(
                        color: Color(0xFF090E1A),
                        border: Border(
                          right: BorderSide(color: Color(0xFF2B3B56), width: 2),
                        ),
                      ),
                      child: ListView(
                        padding: EdgeInsets.zero,
                        children: [
                          _McNavTab(
                            icon: Icons.tune,
                            label: 'All',
                            selected: _category == _SettingsCategory.all,
                            onTap: () => setState(
                              () => _category = _SettingsCategory.all,
                            ),
                          ),
                          const _McNavGroupHeader(label: 'Controls'),
                          _McNavTab(
                            icon: Icons.gamepad_outlined,
                            label: 'Touch',
                            selected: _category == _SettingsCategory.controls,
                            onTap: () => setState(
                              () => _category = _SettingsCategory.controls,
                            ),
                          ),
                          const _McNavGroupHeader(label: 'General'),
                          _McNavTab(
                            icon: Icons.volume_up_outlined,
                            label: 'Audio',
                            selected: _category == _SettingsCategory.audio,
                            onTap: () => setState(
                              () => _category = _SettingsCategory.audio,
                            ),
                          ),
                          _McNavTab(
                            icon: Icons.display_settings_outlined,
                            label: 'Video',
                            selected: _category == _SettingsCategory.video,
                            onTap: () => setState(
                              () => _category = _SettingsCategory.video,
                            ),
                          ),
                          _McNavTab(
                            icon: Icons.person_outline,
                            label: 'Account',
                            selected: _category == _SettingsCategory.account,
                            onTap: () => setState(
                              () => _category = _SettingsCategory.account,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: ListenableBuilder(
                        listenable: state,
                        builder: (context, _) {
                          return SingleChildScrollView(
                            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                              if (_showSection(_SettingsCategory.controls)) ...[
                                const _McSectionHeading(
                                  title: 'CONTROLS',
                                  subtitle: 'Configure touch input and route guides',
                                ),
                                _McSettingRow(
                                  title: 'LEFT-HANDED CONTROLS',
                                  subtitle: 'Place the thumbstick on the right',
                                  trailing: _McBlockyToggle(
                                    value: state.leftHandedControls,
                                    onTap: () => state.setLeftHandedControls(
                                      !state.leftHandedControls,
                                    ),
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 10,
                                  ),
                                  child: _TouchControlSizeRow(
                                    value: state.touchControlScale,
                                    onChanged: state.setTouchControlScale,
                                  ),
                                ),
                                const Divider(
                                  height: 1,
                                  thickness: 1,
                                  color: Color(0xFF1E2C44),
                                ),
                                _McSettingRow(
                                  title: 'TOUCH INPUT CHECK',
                                  subtitle: 'Test movement and action buttons',
                                  trailing: GamePressable(
                                    onTap: () =>
                                        showTouchControlTestModal(context),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 7,
                                      ),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFF13203A),
                                        border: Border.all(
                                          color: const Color(0xFF38BDF8),
                                          width: 1.5,
                                        ),
                                      ),
                                      child: const Text(
                                        'TEST TOUCH CONTROLS',
                                        style: TextStyle(
                                          fontFamily: 'Silkscreen',
                                          color: Color(0xFF38BDF8),
                                          fontSize: 9,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                if (widget.guidedRouteEnabled != null &&
                                    widget.onGuidedRouteChanged != null)
                                  _GuidedRouteSetting(
                                    enabled: widget.guidedRouteEnabled!,
                                    onChanged: widget.onGuidedRouteChanged!,
                                  ),
                              ],
                              if (_showSection(_SettingsCategory.audio)) ...[
                                const SizedBox(height: 14),
                                const _McSectionHeading(
                                  title: 'AUDIO',
                                  subtitle: 'Adjust game volume levels',
                                ),
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 10,
                                  ),
                                  child: _PixelVolumeRow(
                                    label: 'MASTER VOLUME',
                                    value: state.masterVolume,
                                    onChanged: state.setMasterVolume,
                                  ),
                                ),
                                const Divider(
                                  height: 1,
                                  thickness: 1,
                                  color: Color(0xFF1E2C44),
                                ),
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 10,
                                  ),
                                  child: _PixelVolumeRow(
                                    label: 'MUSIC VOLUME',
                                    value: state.musicVolume,
                                    onChanged: state.setMusicVolume,
                                  ),
                                ),
                                const Divider(
                                  height: 1,
                                  thickness: 1,
                                  color: Color(0xFF1E2C44),
                                ),
                                _McSettingRow(
                                  title: 'IN-GAME MUSIC',
                                  subtitle:
                                      'Music for gameplay and cutscenes',
                                  trailing: _McBlockyToggle(
                                    value: state.inGameMusicEnabled,
                                    onTap: () => state.setInGameMusicEnabled(
                                      !state.inGameMusicEnabled,
                                    ),
                                  ),
                                ),
                                const Divider(
                                  height: 1,
                                  thickness: 1,
                                  color: Color(0xFF1E2C44),
                                ),
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 10,
                                  ),
                                  child: _PixelVolumeRow(
                                    label: 'SFX VOLUME',
                                    value: state.sfxVolume,
                                    onChanged: state.setSfxVolume,
                                  ),
                                ),
                                const Divider(
                                  height: 1,
                                  thickness: 1,
                                  color: Color(0xFF1E2C44),
                                ),
                              ],
                              if (_showSection(_SettingsCategory.video)) ...[
                                const SizedBox(height: 14),
                                const _McSectionHeading(
                                  title: 'VIDEO',
                                  subtitle: 'Tune menu motion and shader effects',
                                ),
                                _McSettingRow(
                                  title: 'BACKGROUND MOTION',
                                  subtitle: 'Animate menu backgrounds',
                                  trailing: _McBlockyToggle(
                                    value: state.backgroundMotion,
                                    onTap: () => state.setBackgroundMotion(
                                      !state.backgroundMotion,
                                    ),
                                  ),
                                ),
                                _McSettingRow(
                                  title: 'SHADERS & BLOOM',
                                  subtitle: 'Render glow and lighting passes',
                                  trailing: _McBlockyToggle(
                                    value: state.highQualityShaders,
                                    onTap: () => state.setHighQualityShaders(
                                      !state.highQualityShaders,
                                    ),
                                  ),
                                ),
                              ],
                              if (_showSection(_SettingsCategory.account)) ...[
                                const SizedBox(height: 14),
                                const _McSectionHeading(
                                  title: 'ACCOUNT',
                                  subtitle: 'Manage cloud sync and session',
                                ),
                                ValueListenableBuilder<PlayerSyncStatus>(
                                  valueListenable:
                                      PlayerDatabaseService.instance.syncStatus,
                                  builder: (context, status, _) {
                                    final (label, color) = switch (status) {
                                      PlayerSyncStatus.idle => (
                                        'WAITING FOR SAVE',
                                        const Color(0xFF94A3B8),
                                      ),
                                      PlayerSyncStatus.syncing => (
                                        'SYNCING PROGRESS',
                                        const Color(0xFF38BDF8),
                                      ),
                                      PlayerSyncStatus.cloudSynced => (
                                        'CLOUD SAVE COMPLETE',
                                        const Color(0xFF22C55E),
                                      ),
                                      PlayerSyncStatus.localOnly => (
                                        'SAVED ON THIS DEVICE',
                                        const Color(0xFFF3A833),
                                      ),
                                      PlayerSyncStatus.error => (
                                        'SAVE FAILED',
                                        const Color(0xFFF87171),
                                      ),
                                    };
                                    final canRetry =
                                        (status == PlayerSyncStatus.localOnly &&
                                            PlayerDatabaseService
                                                    .instance
                                                    .activeUid !=
                                                null) ||
                                        status == PlayerSyncStatus.error;
                                    return _McSettingRow(
                                      title: 'SAVE STATUS',
                                      subtitle: label,
                                      subtitleColor: color,
                                      trailing: canRetry
                                          ? GamePressable(
                                              onTap: () => PlayerDatabaseService
                                                  .instance
                                                  .syncCurrentState(),
                                              child: Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 10,
                                                      vertical: 6,
                                                    ),
                                                decoration: BoxDecoration(
                                                  color: const Color(
                                                    0xFF13203A,
                                                  ),
                                                  border: Border.all(
                                                    color: const Color(
                                                      0xFFF3A833,
                                                    ),
                                                    width: 1.5,
                                                  ),
                                                ),
                                                child: const Text(
                                                  'RETRY',
                                                  style: TextStyle(
                                                    fontFamily: 'Silkscreen',
                                                    color: Color(0xFFF3A833),
                                                    fontSize: 9,
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                                ),
                                              ),
                                            )
                                          : const SizedBox.shrink(),
                                    );
                                  },
                                ),
                                _McSettingRow(
                                  title: 'BACKUP & RECOVERY',
                                  subtitle:
                                      'Export or restore progress as JSON',
                                  trailing: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      GamePressable(
                                        onTap: () async {
                                          final backup = PlayerDatabaseService
                                              .instance
                                              .exportBackupJson();
                                          await Clipboard.setData(
                                            ClipboardData(text: backup),
                                          );
                                          if (!context.mounted) return;
                                          ScaffoldMessenger.of(
                                            context,
                                          ).showSnackBar(
                                            const SnackBar(
                                              content: Text(
                                                'Backup JSON copied to clipboard.',
                                              ),
                                            ),
                                          );
                                        },
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 6,
                                          ),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFF13203A),
                                            border: Border.all(
                                              color: const Color(0xFF38BDF8),
                                              width: 1.5,
                                            ),
                                          ),
                                          child: const Text(
                                            'EXPORT',
                                            style: TextStyle(
                                              fontFamily: 'Silkscreen',
                                              color: Color(0xFF38BDF8),
                                              fontSize: 9,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      GamePressable(
                                        onTap: () => showGameDialog<void>(
                                          context: context,
                                          builder: (_) =>
                                              const _BackupRestoreDialog(),
                                        ),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 6,
                                          ),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFF1A4D2E),
                                            border: Border.all(
                                              color: const Color(0xFF22C55E),
                                              width: 1.5,
                                            ),
                                          ),
                                          child: const Text(
                                            'RESTORE',
                                            style: TextStyle(
                                              fontFamily: 'Silkscreen',
                                              color: Colors.white,
                                              fontSize: 9,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                _McSettingRow(
                                  title: 'NOTIFICATIONS',
                                  subtitle:
                                      'Review classroom, sync, and security alerts',
                                  trailing: GamePressable(
                                    onTap: () =>
                                        showNotificationsModal(context),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 6,
                                      ),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFF13203A),
                                        border: Border.all(
                                          color: const Color(0xFF38BDF8),
                                          width: 1.5,
                                        ),
                                      ),
                                      child: const Text(
                                        'OPEN',
                                        style: TextStyle(
                                          fontFamily: 'Silkscreen',
                                          color: Color(0xFF38BDF8),
                                          fontSize: 9,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                _McSettingRow(
                                  title: 'SECURITY & PRIVACY',
                                  subtitle:
                                      'View audit logs, credentials, and report issues',
                                  trailing: GamePressable(
                                    onTap: () => showGameDialog<void>(
                                      context: context,
                                      builder: (_) =>
                                          const _SecurityPrivacyDialog(),
                                    ),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 6,
                                      ),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFF13203A),
                                        border: Border.all(
                                          color: const Color(0xFFF3A833),
                                          width: 1.5,
                                        ),
                                      ),
                                      child: const Text(
                                        'VIEW',
                                        style: TextStyle(
                                          fontFamily: 'Silkscreen',
                                          color: Color(0xFFF3A833),
                                          fontSize: 9,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                _McSettingRow(
                                  title: 'TERMS & CONDITIONS',
                                  subtitle: 'Read app rules and data policy',
                                  trailing: GamePressable(
                                    onTap: () =>
                                        showTermsAndConditionsModal(context),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 7,
                                      ),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFF13203A),
                                        border: Border.all(
                                          color: const Color(0xFF38BDF8),
                                          width: 1.5,
                                        ),
                                      ),
                                      child: const Text(
                                        'READ',
                                        style: TextStyle(
                                          fontFamily: 'Silkscreen',
                                          color: Color(0xFF38BDF8),
                                          fontSize: 9,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                _McSettingRow(
                                  title: 'SIGN OUT',
                                  subtitle: 'Return to the login screen',
                                  trailing: GamePressable(
                                    onTap: () async {
                                      await AuthService.instance.signOut();
                                      if (!context.mounted) return;
                                      Navigator.of(
                                        context,
                                      ).pushNamedAndRemoveUntil(
                                        '/login',
                                        (route) => false,
                                      );
                                    },
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 7,
                                      ),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFF28121B),
                                        border: Border.all(
                                          color: const Color(0xFFF87171),
                                          width: 1.5,
                                        ),
                                      ),
                                      child: const Text(
                                        'LOG OUT',
                                        style: TextStyle(
                                          fontFamily: 'Silkscreen',
                                          color: Color(0xFFF87171),
                                          fontSize: 10,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _McNavGroupHeader extends StatelessWidget {
  const _McNavGroupHeader({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 8, 4),
      decoration: const BoxDecoration(
        border: Border(
          bottom: BorderSide(color: Color(0xFF1E2C44), width: 1),
        ),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Color(0xFF94A3B8),
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _McNavTab extends StatelessWidget {
  const _McNavTab({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GamePressable(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFF16283A) : Colors.transparent,
          border: Border(
            left: BorderSide(
              color: selected ? const Color(0xFF22C55E) : Colors.transparent,
              width: 4,
            ),
            bottom: const BorderSide(color: Color(0xFF1E2C44), width: 1),
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 24,
              height: 24,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: selected
                    ? const Color(0xFF1E3A5F)
                    : const Color(0xFF101A2C),
                border: Border.all(
                  color: selected
                      ? const Color(0xFF38BDF8)
                      : const Color(0xFF3B4D6B),
                  width: 1.5,
                ),
              ),
              child: Icon(
                icon,
                size: 14,
                color: selected
                    ? const Color(0xFF38BDF8)
                    : const Color(0xFF94A3B8),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: selected ? Colors.white : const Color(0xFFCBD5E1),
                  fontSize: 12,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _McSectionHeading extends StatelessWidget {
  const _McSectionHeading({required this.title, required this.subtitle});
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.only(bottom: 8),
      decoration: const BoxDecoration(
        border: Border(
          bottom: BorderSide(color: Color(0xFF2B3B56), width: 1.5),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontFamily: 'Silkscreen',
              color: Color(0xFFF3A833),
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 11),
          ),
        ],
      ),
    );
  }
}

class _McSettingRow extends StatelessWidget {
  const _McSettingRow({
    required this.title,
    required this.subtitle,
    required this.trailing,
    this.subtitleColor = const Color(0xFF94A3B8),
  });

  final String title;
  final String subtitle;
  final Widget trailing;
  final Color subtitleColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: const BoxDecoration(
        border: Border(
          bottom: BorderSide(color: Color(0xFF1E2C44), width: 1),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontFamily: 'Silkscreen',
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(color: subtitleColor, fontSize: 11),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          trailing,
        ],
      ),
    );
  }
}

class _McBlockyToggle extends StatelessWidget {
  const _McBlockyToggle({required this.value, required this.onTap});

  final bool value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GamePressable(
      onTap: onTap,
      child: Container(
        width: 68,
        height: 28,
        decoration: BoxDecoration(
          color: value ? const Color(0xFF1A4D2E) : const Color(0xFF141C2E),
          border: Border.all(
            color: value ? const Color(0xFF22C55E) : const Color(0xFF3B4D6B),
            width: 1.5,
          ),
        ),
        child: Row(
          children: [
            if (value) ...[
              const Expanded(
                child: Center(
                  child: Text(
                    'ON',
                    style: TextStyle(
                      fontFamily: 'Silkscreen',
                      color: Colors.white,
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              Container(
                width: 24,
                height: 24,
                margin: const EdgeInsets.all(1),
                decoration: BoxDecoration(
                  color: const Color(0xFFE2E8F0),
                  border: Border.all(
                    color: const Color(0xFF0F172A),
                    width: 1.5,
                  ),
                ),
              ),
            ] else ...[
              Container(
                width: 24,
                height: 24,
                margin: const EdgeInsets.all(1),
                decoration: BoxDecoration(
                  color: const Color(0xFF94A3B8),
                  border: Border.all(
                    color: const Color(0xFF0F172A),
                    width: 1.5,
                  ),
                ),
              ),
              const Expanded(
                child: Center(
                  child: Text(
                    'OFF',
                    style: TextStyle(
                      fontFamily: 'Silkscreen',
                      color: Color(0xFF94A3B8),
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _GuidedRouteSetting extends StatefulWidget {
  const _GuidedRouteSetting({
    required this.enabled,
    required this.onChanged,
  });

  final bool enabled;
  final ValueChanged<bool> onChanged;

  @override
  State<_GuidedRouteSetting> createState() => _GuidedRouteSettingState();
}

class _GuidedRouteSettingState extends State<_GuidedRouteSetting> {
  late bool _enabled;

  @override
  void initState() {
    super.initState();
    _enabled = widget.enabled;
  }

  @override
  void didUpdateWidget(covariant _GuidedRouteSetting oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.enabled != oldWidget.enabled) {
      _enabled = widget.enabled;
    }
  }

  void _toggle() {
    final nextValue = !_enabled;
    setState(() => _enabled = nextValue);
    widget.onChanged(nextValue);
  }

  @override
  Widget build(BuildContext context) {
    return _McSettingRow(
      title: 'SHOW GUIDED ROUTE',
      subtitle: 'Draw the campus path to your next goal',
      trailing: _McBlockyToggle(value: _enabled, onTap: _toggle),
    );
  }
}

class _TouchControlTestDialog extends StatefulWidget {
  const _TouchControlTestDialog();

  @override
  State<_TouchControlTestDialog> createState() =>
      _TouchControlTestDialogState();
}

class _TouchControlTestDialogState extends State<_TouchControlTestDialog> {
  Offset _direction = Offset.zero;
  bool _actionPressed = false;

  String get _directionLabel {
    if (_direction == Offset.zero) return 'THUMBSTICK IDLE';
    if (_direction.dx.abs() > _direction.dy.abs()) {
      return _direction.dx > 0 ? 'MOVING RIGHT' : 'MOVING LEFT';
    }
    return _direction.dy > 0 ? 'MOVING DOWN' : 'MOVING UP';
  }

  @override
  Widget build(BuildContext context) {
    final state = NetTraceAppState.instance;
    return _PixelModalShell(
      title: 'TOUCH CONTROL TEST',
      maxWidth: 460,
      child: ListenableBuilder(
        listenable: state,
        builder: (context, _) => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'DRAG THE STICK, THEN TAP TEST ACTION.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Silkscreen',
                color: Color(0xFFCBD5E1),
                fontSize: 9,
              ),
            ),
            const SizedBox(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: state.leftHandedControls
                  ? [
                      _buildActionButton(state.touchControlScale),
                      _buildThumbstick(state.touchControlScale),
                    ]
                  : [
                      _buildThumbstick(state.touchControlScale),
                      _buildActionButton(state.touchControlScale),
                    ],
            ),
            const SizedBox(height: 14),
            Text(
              _actionPressed ? 'ACTION INPUT RECEIVED' : _directionLabel,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: 'Silkscreen',
                color: Color(0xFF38E8FF),
                fontSize: 10,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildThumbstick(double scale) => Transform.scale(
    scale: scale,
    child: VirtualThumbstick(
      onDirectionChanged: (value) => setState(() {
        _direction = value;
        if (value != Offset.zero) _actionPressed = false;
      }),
    ),
  );

  Widget _buildActionButton(double scale) => Transform.scale(
    scale: scale,
    child: CyberButton(
      label: 'TEST ACTION',
      width: 148,
      height: 52,
      variant: PixelButtonVariant.primary,
      showChevron: false,
      onTap: () => setState(() {
        _direction = Offset.zero;
        _actionPressed = true;
      }),
    ),
  );
}

class _TouchControlSizeRow extends StatelessWidget {
  const _TouchControlSizeRow({required this.value, required this.onChanged});

  final double value;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'TOUCH CONTROL SIZE',
              style: TextStyle(
                fontFamily: 'Silkscreen',
                color: Colors.white,
                fontSize: 10,
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              '${(value * 100).round()}%',
              style: const TextStyle(
                fontFamily: 'Silkscreen',
                color: Color(0xFFF3A833),
                fontSize: 10,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        const Text(
          'Scale the thumbstick and action buttons',
          style: TextStyle(color: Color(0xFF94A3B8), fontSize: 11),
        ),
        const SizedBox(height: 4),
        Semantics(
          label: 'Touch control size',
          value: '${(value * 100).round()}%',
          slider: true,
          child: SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 6,
              trackShape: const RectangularSliderTrackShape(),
              activeTrackColor: const Color(0xFF38BDF8),
              inactiveTrackColor: const Color(0xFF1E293B),
              thumbShape: const _McSquareSliderThumb(),
              overlayShape: SliderComponentShape.noOverlay,
            ),
            child: Slider(
              value: value,
              min: 0.8,
              max: 1.3,
              divisions: 5,
              label: '${(value * 100).round()}%',
              onChanged: onChanged,
            ),
          ),
        ),
      ],
    );
  }
}

class _McSquareSliderThumb extends SliderComponentShape {
  const _McSquareSliderThumb();

  @override
  Size getPreferredSize(bool isEnabled, bool isDiscrete) => const Size(18, 22);

  @override
  void paint(
    PaintingContext context,
    Offset center, {
    required Animation<double> activationAnimation,
    required Animation<double> enableAnimation,
    required bool isDiscrete,
    required TextPainter labelPainter,
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required TextDirection textDirection,
    required double value,
    required double textScaleFactor,
    required Size sizeWithOverflow,
  }) {
    final canvas = context.canvas;
    final rect = Rect.fromCenter(center: center, width: 16, height: 22);
    canvas.drawRect(rect, Paint()..color = const Color(0xFFE2E8F0));
    canvas.drawRect(
      rect,
      Paint()
        ..color = const Color(0xFF0F172A)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }
}

class _PixelVolumeRow extends StatelessWidget {
  const _PixelVolumeRow({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final double value;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final int activeBlocks = (value * 10).round().clamp(0, 10);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: const TextStyle(
                fontFamily: 'Silkscreen',
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              '${activeBlocks * 10}%',
              style: const TextStyle(
                fontFamily: 'Silkscreen',
                color: Color(0xFFF3A833),
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            _StepSquareButton(
              symbol: '-',
              onTap: () => onChanged((activeBlocks - 1) / 10.0),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Row(
                children: List.generate(10, (index) {
                  final bool filled = index < activeBlocks;
                  return Expanded(
                    child: GamePressable(
                      onTap: () => onChanged((index + 1) / 10.0),
                      child: Container(
                        height: 18,
                        margin: EdgeInsets.only(right: index < 9 ? 4 : 0),
                        decoration: BoxDecoration(
                          color: filled
                              ? const Color(0xFF38E8FF)
                              : const Color(0xFF141C2E),
                          border: Border.all(
                            color: filled
                                ? const Color(0xFF38E8FF)
                                : const Color(0xFF546082),
                            width: 1.5,
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ),
            const SizedBox(width: 8),
            _StepSquareButton(
              symbol: '+',
              onTap: () => onChanged((activeBlocks + 1) / 10.0),
            ),
          ],
        ),
      ],
    );
  }
}

class _StepSquareButton extends StatelessWidget {
  const _StepSquareButton({required this.symbol, required this.onTap});

  final String symbol;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GamePressable(
      onTap: onTap,
      child: Container(
        width: 28,
        height: 26,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: const Color(0xFF141C2E),
          border: Border.all(color: const Color(0xFF546082), width: 1.5),
        ),
        child: Text(
          symbol,
          style: const TextStyle(
            fontFamily: 'Silkscreen',
            color: Colors.white,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _NotificationsDialog extends StatelessWidget {
  const _NotificationsDialog();

  String _formatTime(int timestampMs) {
    if (timestampMs <= 0) return '';
    final dt = DateTime.fromMillisecondsSinceEpoch(timestampMs);
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')} $hh:$mm';
  }

  @override
  Widget build(BuildContext context) {
    final service = ActivityLogService.instance;
    return _PixelModalShell(
      title: 'NOTIFICATIONS',
      maxWidth: 520,
      child: ListenableBuilder(
        listenable: service,
        builder: (context, _) {
          final items = service.notifications;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'UNREAD: ${service.unreadNotificationCount}',
                    style: const TextStyle(
                      fontFamily: 'Silkscreen',
                      color: Color(0xFF38BDF8),
                      fontSize: 10,
                    ),
                  ),
                  Wrap(
                    spacing: 8,
                    children: [
                      TextButton(
                        onPressed: service.unreadNotificationCount == 0
                            ? null
                            : service.markAllNotificationsRead,
                        child: const Text('MARK ALL READ'),
                      ),
                      TextButton(
                        onPressed:
                            items.isEmpty ? null : service.clearNotifications,
                        child: const Text('CLEAR'),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Expanded(
                child: items.isEmpty
                    ? const Center(
                        child: Text(
                          'No notifications yet.',
                          style: TextStyle(color: Color(0xFF94A3B8)),
                        ),
                      )
                    : ListView.separated(
                        itemCount: items.length,
                        separatorBuilder: (_, _) => const Divider(
                          height: 1,
                          color: Color(0xFF1E2C44),
                        ),
                        itemBuilder: (context, index) {
                          final item = items[index];
                          final accent = switch (item.category) {
                            'security' => const Color(0xFFF3A833),
                            'classroom' => const Color(0xFF38BDF8),
                            'sync' => const Color(0xFF22C55E),
                            _ => const Color(0xFF94A3B8),
                          };
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  width: 8,
                                  height: 8,
                                  margin: const EdgeInsets.only(top: 5),
                                  color: item.read
                                      ? const Color(0xFF334155)
                                      : accent,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        item.title,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w700,
                                          fontSize: 12,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        item.body,
                                        style: const TextStyle(
                                          color: Color(0xFFCBD5E1),
                                          fontSize: 11,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  _formatTime(item.timestampMs),
                                  style: const TextStyle(
                                    fontFamily: 'monospace',
                                    color: Color(0xFF64748B),
                                    fontSize: 10,
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _BackupRestoreDialog extends StatefulWidget {
  const _BackupRestoreDialog();

  @override
  State<_BackupRestoreDialog> createState() => _BackupRestoreDialogState();
}

class _BackupRestoreDialogState extends State<_BackupRestoreDialog> {
  final TextEditingController _controller = TextEditingController();
  bool _busy = false;
  String? _status;
  bool _isError = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _export() async {
    final json = PlayerDatabaseService.instance.exportBackupJson();
    _controller.text = json;
    await Clipboard.setData(ClipboardData(text: json));
    if (!mounted) return;
    setState(() {
      _isError = false;
      _status = 'Backup JSON copied to clipboard.';
    });
  }

  Future<void> _restore() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _status = null;
      _isError = false;
    });
    final error = await PlayerDatabaseService.instance.restoreBackupJson(
      _controller.text,
    );
    if (!mounted) return;
    setState(() {
      _busy = false;
      _isError = error != null;
      _status = error ?? 'Backup restored and synced.';
    });
  }

  @override
  Widget build(BuildContext context) {
    return _PixelModalShell(
      title: 'BACKUP & RECOVERY',
      maxWidth: 540,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Export your progress and settings as JSON, or paste a saved backup to recover progress.',
            style: TextStyle(color: Color(0xFFCBD5E1), fontSize: 11.5),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: TextField(
              controller: _controller,
              enabled: !_busy,
              maxLines: null,
              expands: true,
              textAlignVertical: TextAlignVertical.top,
              style: const TextStyle(
                fontFamily: 'monospace',
                color: Colors.white,
                fontSize: 11,
              ),
              decoration: const InputDecoration(
                hintText: 'Paste NetTrace backup JSON here',
                filled: true,
                fillColor: Color(0xFF090E1A),
                border: OutlineInputBorder(),
              ),
            ),
          ),
          if (_status != null) ...[
            const SizedBox(height: 8),
            Text(
              _status!,
              style: TextStyle(
                color: _isError
                    ? const Color(0xFFF87171)
                    : const Color(0xFF4ADE80),
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              CyberButton(
                label: 'EXPORT JSON',
                width: 155,
                height: 36,
                variant: PixelButtonVariant.secondary,
                showChevron: false,
                onTap: _busy ? null : _export,
              ),
              CyberButton(
                label: _busy ? 'RESTORING...' : 'RESTORE',
                width: 155,
                height: 36,
                variant: PixelButtonVariant.primary,
                showChevron: false,
                onTap: _busy ? null : _restore,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TermsAndConditionsDialog extends StatelessWidget {
  const _TermsAndConditionsDialog();

  static const _sections = <(String, String)>[
    (
      '1. EDUCATIONAL USE & FAIR PLAY',
      'NetTrace teaches CCNA networking concepts through interactive missions and labs. Use the app for learning, practice, and classroom assignments.',
    ),
    (
      '2. ACCOUNTS, GUEST MODE & OFFLINE POLICY',
      'Guest progress stays on your device. Google and GitHub accounts sync progress to Firebase Firestore. Google-connected sessions require an active internet connection and sign out when offline.',
    ),
    (
      '3. CLASSROOMS & INSTRUCTOR ACCESS',
      'Instructors create classrooms, manage tasks, and review student submissions. Students must join with a valid class code and submit their own work.',
    ),
    (
      '4. ACCEPTABLE CONTENT & PRIVACY',
      'Do not enter real passwords, private keys, or sensitive personal data into classroom answers, nicknames, or study notes.',
    ),
    (
      '5. SECURITY REPORTING & UPDATES',
      'Report suspicious activity or access issues from Security & Privacy. Access may change when your classroom role changes or membership ends.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return _PixelModalShell(
      title: 'TERMS & CONDITIONS',
      maxWidth: 540,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'By signing in or continuing as Guest, you agree to these NetTrace terms.',
            style: TextStyle(color: Color(0xFF94A3B8), fontSize: 11.5),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: ListView.separated(
              itemCount: _sections.length,
              separatorBuilder: (_, _) =>
                  const Divider(height: 14, color: Color(0xFF1E2C44)),
              itemBuilder: (context, index) {
                final (heading, body) = _sections[index];
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      heading,
                      style: const TextStyle(
                        fontFamily: 'Silkscreen',
                        color: Color(0xFFF3A833),
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      body,
                      style: const TextStyle(
                        color: Color(0xFFCBD5E1),
                        fontSize: 12,
                        height: 1.4,
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerRight,
            child: CyberButton(
              label: 'CLOSE',
              width: 120,
              height: 36,
              variant: PixelButtonVariant.primary,
              showChevron: false,
              onTap: () => Navigator.of(context).pop(),
            ),
          ),
        ],
      ),
    );
  }
}
