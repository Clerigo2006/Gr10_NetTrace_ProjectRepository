import 'package:flutter/material.dart';
import 'package:nettrace_development/services/auth_service.dart';
import 'package:nettrace_development/services/player_database_service.dart';
import 'package:nettrace_development/state/app_state.dart';
import 'package:nettrace_development/widget/cyber_button.dart';
import 'package:nettrace_development/widget/input_field.dart';
import 'package:nettrace_development/widget/game_transitions.dart';
import 'package:nettrace_development/widget/game_pressable.dart';
import 'package:nettrace_development/widget/virtual_thumbstick.dart';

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

Future<void> showSettingsModal(BuildContext context) {
  return showGameDialog<void>(
    context: context,
    barrierColor: Colors.black.withValues(alpha: 0.72),
    builder: (_) => const _SettingsDialog(),
  );
}

Future<void> showTouchControlTestModal(BuildContext context) {
  return showGameDialog<void>(
    context: context,
    barrierColor: Colors.black.withValues(alpha: 0.72),
    builder: (_) => const _TouchControlTestDialog(),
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
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                CyberButton(
                  label: 'SIGN OUT',
                  width: 140,
                  height: 38,
                  variant: PixelButtonVariant.secondary,
                  showChevron: false,
                  onTap: () async {
                    await AuthService.instance.signOut();
                    if (!context.mounted) return;
                    Navigator.of(context)
                        .pushNamedAndRemoveUntil('/login', (route) => false);
                  },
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
class _SettingsDialog extends StatelessWidget {
  const _SettingsDialog();

  @override
  Widget build(BuildContext context) {
    final state = NetTraceAppState.instance;

    return _PixelModalShell(
      title: 'SETTINGS',
      maxWidth: 460,
      child: ListenableBuilder(
        listenable: state,
        builder: (context, _) {
          return SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _PixelVolumeRow(
                  label: 'MASTER VOLUME',
                  value: state.masterVolume,
                  onChanged: state.setMasterVolume,
                ),
                const SizedBox(height: 14),
                _PixelVolumeRow(
                  label: 'SFX VOLUME',
                  value: state.sfxVolume,
                  onChanged: state.setSfxVolume,
                ),
                const SizedBox(height: 18),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'LEFT-HANDED CONTROLS',
                      style: TextStyle(
                        fontFamily: 'Silkscreen',
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    CyberButton(
                      label: state.leftHandedControls ? 'ON' : 'OFF',
                      width: 82,
                      height: 32,
                      variant: state.leftHandedControls
                          ? PixelButtonVariant.primary
                          : PixelButtonVariant.secondary,
                      showChevron: false,
                      onTap: () => state.setLeftHandedControls(
                        !state.leftHandedControls,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                _TouchControlSizeRow(
                  value: state.touchControlScale,
                  onChanged: state.setTouchControlScale,
                ),
                const SizedBox(height: 10),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: () => showTouchControlTestModal(context),
                    icon: const Icon(Icons.gamepad_outlined, size: 18),
                    label: const Text('TEST TOUCH CONTROLS'),
                  ),
                ),
                const SizedBox(height: 14),
                ValueListenableBuilder<PlayerSyncStatus>(
                  valueListenable: PlayerDatabaseService.instance.syncStatus,
                  builder: (context, status, _) {
                    final (label, color) = switch (status) {
                      PlayerSyncStatus.idle => (
                        'WAITING FOR SAVE',
                        const Color(0xFF94A3B8),
                      ),
                      PlayerSyncStatus.syncing => (
                        'SYNCING PROGRESS',
                        const Color(0xFF38E8FF),
                      ),
                      PlayerSyncStatus.cloudSynced => (
                        'CLOUD SAVE COMPLETE',
                        const Color(0xFF4ADE80),
                      ),
                      PlayerSyncStatus.localOnly => (
                        'SAVED ON THIS DEVICE',
                        const Color(0xFFFBBF24),
                      ),
                      PlayerSyncStatus.error => (
                        'SAVE FAILED',
                        const Color(0xFFF87171),
                      ),
                    };
                    return Align(
                      alignment: Alignment.centerLeft,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            label,
                            style: TextStyle(
                              fontFamily: 'Silkscreen',
                              color: color,
                              fontSize: 9,
                            ),
                          ),
                          if ((status == PlayerSyncStatus.localOnly &&
                                  PlayerDatabaseService.instance.activeUid !=
                                      null) ||
                              status == PlayerSyncStatus.error) ...[
                            const SizedBox(width: 8),
                            TextButton(
                              onPressed: () => PlayerDatabaseService.instance
                                  .syncCurrentState(),
                              child: const Text('RETRY'),
                            ),
                          ],
                        ],
                      ),
                    );
                  },
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'BACKGROUND MOTION',
                      style: TextStyle(
                        fontFamily: 'Silkscreen',
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    CyberButton(
                      label: state.backgroundMotion ? 'ON' : 'OFF',
                      width: 100,
                      height: 34,
                      variant: state.backgroundMotion
                          ? PixelButtonVariant.primary
                          : PixelButtonVariant.secondary,
                      showChevron: false,
                      onTap: () =>
                          state.setBackgroundMotion(!state.backgroundMotion),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'SHADERS & BLOOM',
                      style: TextStyle(
                        fontFamily: 'Silkscreen',
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    CyberButton(
                      label: state.highQualityShaders ? 'ON' : 'OFF',
                      width: 100,
                      height: 34,
                      variant: state.highQualityShaders
                          ? PixelButtonVariant.primary
                          : PixelButtonVariant.secondary,
                      showChevron: false,
                      onTap: () => state.setHighQualityShaders(
                        !state.highQualityShaders,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    CyberButton(
                      label: 'LOG OUT',
                      width: 135,
                      height: 38,
                      variant: PixelButtonVariant.secondary,
                      showChevron: false,
                      onTap: () async {
                        await AuthService.instance.signOut();
                        if (!context.mounted) return;
                        Navigator.of(
                          context,
                        ).pushNamedAndRemoveUntil('/login', (route) => false);
                      },
                    ),
                    CyberButton(
                      label: 'DONE',
                      width: 135,
                      height: 38,
                      variant: PixelButtonVariant.primary,
                      showChevron: false,
                      onTap: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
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
              ),
            ),
          ],
        ),
        Semantics(
          label: 'Touch control size',
          value: '${(value * 100).round()}%',
          slider: true,
          child: Slider(
            value: value,
            min: 0.8,
            max: 1.3,
            divisions: 5,
            label: '${(value * 100).round()}%',
            onChanged: onChanged,
          ),
        ),
      ],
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
