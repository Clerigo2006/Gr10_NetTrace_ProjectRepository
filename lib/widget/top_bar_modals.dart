import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:nettrace_development/services/activity_log_service.dart';
import 'package:nettrace_development/services/auth_service.dart';
import 'package:nettrace_development/services/game_updates_service.dart';
import 'package:nettrace_development/services/player_database_service.dart';
import 'package:nettrace_development/services/security_report_service.dart';
import 'package:nettrace_development/services/study_notes_service.dart';
import 'package:nettrace_development/state/app_state.dart';
import 'package:nettrace_development/widget/cyber_button.dart';
import 'package:nettrace_development/widget/input_field.dart';
import 'package:nettrace_development/widget/leaderboard_screen.dart';
import 'package:nettrace_development/widget/nettrace_theme.dart';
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

Future<void> showLeaderboardModal(BuildContext context) {
  return Navigator.of(context).push<void>(
    MaterialPageRoute<void>(
      builder: (_) => const LeaderboardScreen(),
    ),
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
  GameUpdatesService.instance.loadAndMergeNotifications();
  return showGameDialog<void>(
    context: context,
    barrierColor: Colors.black.withValues(alpha: 0.72),
    builder: (_) => const _NotificationsDialog(),
  );
}

Future<void> showPlayerReportModal(BuildContext context) {
  return showGameDialog<void>(
    context: context,
    barrierColor: Colors.black.withValues(alpha: 0.72),
    builder: (_) => const _SecurityPrivacyDialog(),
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
    final mq = MediaQuery.of(context);
    final bool keyboardOpen = mq.viewInsets.bottom > 60.0;
    final double availH =
        mq.size.height - mq.viewInsets.bottom - (keyboardOpen ? 8.0 : 28.0);

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: EdgeInsets.symmetric(
        horizontal: keyboardOpen ? 12 : 24,
        vertical: keyboardOpen ? 4 : 14,
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: maxWidth,
          maxHeight: availH.clamp(64.0, 440.0),
        ),
        child: CustomPaint(
          painter: const PixelChamferPainter(
            fillColor: Color(0xFF101726),
            borderColor: Color(0xFF546082),
            notchSize: 5,
            borderWidth: 2,
          ),
          child: Padding(
            padding: keyboardOpen
                ? const EdgeInsets.fromLTRB(14, 8, 14, 8)
                : const EdgeInsets.fromLTRB(20, 14, 20, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'Silkscreen',
                          color: const Color(0xFFF3A833),
                          fontSize: keyboardOpen ? 12 : 14,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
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
                SizedBox(height: keyboardOpen ? 4 : 8),
                Container(height: 2, color: const Color(0xFF2B3550)),
                SizedBox(height: keyboardOpen ? 6 : 12),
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

  static const List<List<String>> _portRows = [
    ['22', 'SSH', 'Encrypted remote CLI'],
    ['23', 'Telnet', 'Unencrypted remote CLI'],
    ['53', 'DNS', 'Domain name to IP lookup'],
    ['67/68', 'DHCP', 'DORA automatic IP lease'],
    ['80', 'HTTP', 'Web traffic (unencrypted)'],
    ['443', 'HTTPS', 'TLS encrypted web traffic'],
  ];

  static const List<List<String>> _iosCommandRows = [
    ['enable', 'Enter privileged EXEC (#)'],
    ['conf t', 'Enter global config (config)#'],
    ['int <port>', 'Enter interface config (config-if)#'],
    ['ip address <ip> <mask>', 'Assign IPv4 address to interface'],
    ['no shutdown', 'Bring interface administratively UP'],
    ['show ip int brief', 'Check port status and IPv4'],
    ['show running-config', 'Inspect active device config'],
  ];

  static const List<List<String>> _vlanRows = [
    ['vlan <id>', 'Create a Layer 2 VLAN in global config'],
    ['switchport mode access', 'Bind port to a single VLAN'],
    ['switchport access vlan <id>', 'Assign host port to target VLAN'],
    ['switchport mode trunk', 'Carry tagged 802.1Q VLAN traffic'],
    ['switchport port-security', 'Limit MAC addresses per port'],
    ['show vlan brief', 'Verify VLAN IDs and member ports'],
  ];

  static const List<List<String>> _routingSecurityRows = [
    ['ip route <net> <mask> <hop>', 'Add a static or default route'],
    ['router ospf <id>', 'Start OSPF Area 0 routing process'],
    ['network <net> <wild> area 0', 'Advertise subnet with wildcard mask'],
    ['ip dhcp pool <name>', 'Define router DHCPv4 lease pool'],
    ['access-list <id> permit|deny', 'Filter traffic at L3/L4 boundary'],
    ['ip nat inside / outside', 'Mark LAN and WAN interfaces for NAT'],
  ];

  @override
  void initState() {
    super.initState();
    _notesController = TextEditingController(
      text: NetTraceAppState.instance.scratchpadText,
    );
    StudyNotesService.instance.addListener(_onRemoteNotesChanged);
    if (Firebase.apps.isNotEmpty) {
      unawaited(StudyNotesService.instance.fetchNotes());
    }
  }

  @override
  void dispose() {
    StudyNotesService.instance.removeListener(_onRemoteNotesChanged);
    _notesController.dispose();
    super.dispose();
  }

  void _onRemoteNotesChanged() {
    if (mounted) setState(() {});
  }

  void _saveNotes() {
    NetTraceAppState.instance.saveScratchpad(_notesController.text);
    setState(() => _savedFeedback = true);
  }

  @override
  Widget build(BuildContext context) {
    final unlocked = NetTraceAppState.instance.unlockedLessons;

    return _PixelModalShell(
      title: 'STUDY NOTES',
      maxWidth: 620,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final double navW = constraints.maxWidth < 380 ? 112.0 : 156.0;
          return Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                width: navW,
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _NoteTopicTile(
                        label: 'Cabling & OSI',
                        selected: _selectedTab == 0,
                        onTap: () => setState(() => _selectedTab = 0),
                      ),
                      _NoteTopicTile(
                        label: 'IP & Binary',
                        selected: _selectedTab == 1,
                        onTap: () => setState(() => _selectedTab = 1),
                      ),
                      _NoteTopicTile(
                        label: 'Ports & DHCP',
                        selected: _selectedTab == 2,
                        onTap: () => setState(() => _selectedTab = 2),
                      ),
                      _NoteTopicTile(
                        label: 'Cisco IOS CLI',
                        selected: _selectedTab == 3,
                        onTap: () => setState(() => _selectedTab = 3),
                      ),
                      _NoteTopicTile(
                        label: 'VLANs & Switch',
                        selected: _selectedTab == 4,
                        onTap: () => setState(() => _selectedTab = 4),
                      ),
                      _NoteTopicTile(
                        label: 'Routing & ACLs',
                        selected: _selectedTab == 5,
                        onTap: () => setState(() => _selectedTab = 5),
                      ),
                      _NoteTopicTile(
                        label: 'Field lessons (${unlocked.length})',
                        selected: _selectedTab == 6,
                        onTap: () => setState(() => _selectedTab = 6),
                      ),
                      _NoteTopicTile(
                        label: 'SCRATCHPAD',
                        selected: _selectedTab == 7,
                        onTap: () => setState(() => _selectedTab = 7),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.all(Radius.circular(9)),
                    color: const Color(0xFF0D1526),
                    border: Border.all(
                      color: const Color(0xFF2B3550),
                      width: 1.3,
                    ),
                  ),
                  child: GameContentTransition(
                    selection: _selectedTab,
                    child: switch (_selectedTab) {
                      0 => _buildCablingAndOsi(),
                      1 => _buildIpAddressing(),
                      2 => _buildPortsAndDhcp(),
                      3 => _buildIosCliNotes(),
                      4 => _buildVlansAndSwitching(),
                      5 => _buildRoutingAndSecurity(),
                      6 => _buildFieldLessons(unlocked),
                      _ => _buildScratchpad(),
                    },
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildCablingAndOsi() {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Straight-through or cross-over',
            style: TextStyle(
              fontFamily: 'monospace',
              color: Color(0xFFF8FAFC),
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Use straight-through between unlike devices, such as a PC and a switch. Use cross-over between like devices, such as two switches.',
            style: TextStyle(
              color: Color(0xFFCBD5E1),
              fontSize: 12.5,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'Unlocked in Computer Lab 1',
            style: TextStyle(
              fontFamily: 'monospace',
              color: Color(0xFF94A3B8),
              fontSize: 11,
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            'OSI MODEL',
            style: TextStyle(
              fontFamily: 'Silkscreen',
              color: NetTraceColors.cyan,
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          ...[
            ..._osiRows,
            ...StudyNotesService.instance
                .extraRowsForTopic('osi')
                .map(
                  (r) => [
                    r.isNotEmpty ? r[0] : 'NOTE',
                    r.length > 1 ? r[1] : '',
                    r.length > 2 ? r[2] : '',
                    r.length > 3 ? r[3] : '',
                  ],
                ),
          ].map(
            (row) => Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                color: const Color(0xFF101722),
                child: Row(
                  children: [
                    SizedBox(
                      width: 28,
                      child: Text(
                        row[0],
                        style: const TextStyle(
                          fontFamily: 'Silkscreen',
                          color: Color(0xFFF3A833),
                          fontSize: 9.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Expanded(
                      flex: 2,
                      child: Text(
                        row[1],
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      flex: 3,
                      child: Text(
                        '${row[2]} · ${row[3]}',
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Color(0xFF94A3B8),
                          fontSize: 11,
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

  Widget _buildIpAddressing() {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'IPV4 SUBNET MASKS',
            style: TextStyle(
              fontFamily: 'Silkscreen',
              color: NetTraceColors.cyan,
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Match subnet masks and default gateways inside the same LAN before testing reachability across routers.',
            style: TextStyle(
              color: Color(0xFFCBD5E1),
              fontSize: 12,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 8),
          _noteCard(
            title: '8-BIT BINARY WEIGHTS',
            body: 'Each IPv4 octet uses 8 bit positions: 128, 64, 32, 16, 8, 4, 2, 1. Add the active 1-bits to convert binary to decimal.',
          ),
          const SizedBox(height: 10),
          ...[
            ..._subnetRows,
            ...StudyNotesService.instance
                .extraRowsForTopic('subnet')
                .map(
                  (r) => [
                    r.isNotEmpty ? r[0] : 'NOTE',
                    r.length > 1 ? r[1] : '',
                    r.length > 2 ? r[2] : '',
                  ],
                ),
          ].map(
            (row) => Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                color: const Color(0xFF101722),
                child: Row(
                  children: [
                    SizedBox(
                      width: 38,
                      child: Text(
                        row[0],
                        style: const TextStyle(
                          fontFamily: 'Silkscreen',
                          color: Color(0xFFF3A833),
                          fontSize: 9.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Expanded(
                      flex: 2,
                      child: Text(
                        row[1],
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11.5,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      flex: 2,
                      child: Text(
                        row[2],
                        overflow: TextOverflow.ellipsis,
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
        ],
      ),
    );
  }

  Widget _buildPortsAndDhcp() {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _noteSectionTitle('COMMON TCP/UDP PORTS'),
          const SizedBox(height: 8),
          _noteCard(
            title: 'DHCP DORA LEASE CYCLE',
            body: 'Hosts obtain automatic IPv4 leases in four steps: Discover -> Offer -> Request -> Acknowledge.',
          ),
          const SizedBox(height: 8),
          ...[
            ..._portRows,
            ...StudyNotesService.instance
                .extraRowsForTopic('ports')
                .map(
                  (r) => [
                    r.isNotEmpty ? r[0] : 'NOTE',
                    r.length > 1 ? r[1] : 'Topic',
                    r.length > 2 ? r[2] : '',
                  ],
                ),
          ].map((row) => _noteKeyValueRow(row[0], '${row[1]} · ${row[2]}')),
        ],
      ),
    );
  }

  Widget _buildIosCliNotes() {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _noteSectionTitle('CISCO IOS CLI ESSENTIALS'),
          const SizedBox(height: 8),
          _noteCard(
            title: 'HIERARCHY & HELP',
            body: 'Router> (User EXEC) -> Router# (Privileged) -> Router(config)# (Global) -> Router(config-if)# (Interface). Type "?" anytime to list commands.',
          ),
          const SizedBox(height: 8),
          ...[
            ..._iosCommandRows,
            ...StudyNotesService.instance
                .extraRowsForTopic('ios')
                .map(
                  (r) => [
                    r.isNotEmpty ? r[0] : 'cmd',
                    r.length > 1 ? r[1] : '',
                  ],
                ),
          ].map((row) => _noteKeyValueRow(row[0], row[1])),
        ],
      ),
    );
  }

  Widget _buildVlansAndSwitching() {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _noteSectionTitle('VLANS, TRUNKS & PORT SECURITY'),
          const SizedBox(height: 8),
          _noteCard(
            title: 'ACCESS VS 802.1Q TRUNK',
            body: 'Access ports carry one VLAN to end hosts. Trunk ports carry multiple tagged VLANs between switches or a router-on-a-stick.',
          ),
          const SizedBox(height: 8),
          ...[
            ..._vlanRows,
            ...StudyNotesService.instance
                .extraRowsForTopic('vlan')
                .map(
                  (r) => [
                    r.isNotEmpty ? r[0] : 'vlan',
                    r.length > 1 ? r[1] : '',
                  ],
                ),
          ].map((row) => _noteKeyValueRow(row[0], row[1])),
        ],
      ),
    );
  }

  Widget _buildRoutingAndSecurity() {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _noteSectionTitle('ROUTING, OSPF, NAT & WI-FI'),
          const SizedBox(height: 8),
          _noteCard(
            title: 'TROUBLESHOOTING & WI-FI CHANNELS',
            body: 'Check L1 cables and link lights first, then L2 VLANs/trunks, then L3 IP/subnet/routes. On 2.4 GHz Wi-Fi, use non-overlapping channels 1, 6, or 11.',
          ),
          const SizedBox(height: 8),
          ...[
            ..._routingSecurityRows,
            ...StudyNotesService.instance
                .extraRowsForTopic('routing')
                .map(
                  (r) => [
                    r.isNotEmpty ? r[0] : 'route',
                    r.length > 1 ? r[1] : '',
                  ],
                ),
          ].map((row) => _noteKeyValueRow(row[0], row[1])),
        ],
      ),
    );
  }

  Widget _noteSectionTitle(String title) => Text(
    title,
    style: const TextStyle(
      fontFamily: 'Silkscreen',
      color: NetTraceColors.cyan,
      fontSize: 10.5,
      fontWeight: FontWeight.w700,
    ),
  );

  Widget _noteCard({required String title, required String body}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      color: const Color(0xFF101722),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontFamily: 'Silkscreen',
              color: Color(0xFFF3A833),
              fontSize: 9.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            body,
            style: const TextStyle(
              color: Color(0xFFCBD5E1),
              fontSize: 11.5,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _noteKeyValueRow(String keyText, String valueText) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        color: const Color(0xFF101722),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 2,
              child: Text(
                keyText,
                style: const TextStyle(
                  fontFamily: 'monospace',
                  color: Color(0xFFF3A833),
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 3,
              child: Text(
                valueText,
                style: const TextStyle(
                  color: Color(0xFFCBD5E1),
                  fontSize: 11,
                  height: 1.3,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFieldLessons(List<UnlockedLessonNote> unlocked) {
    if (unlocked.isEmpty) {
      return const Center(
        child: Text(
          'Complete Oroquieta Field Labs to unlock campus notes here.',
          textAlign: TextAlign.center,
          style: TextStyle(color: Color(0xFF94A3B8), fontSize: 12, height: 1.4),
        ),
      );
    }
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'OROQUIETA FIELD LESSONS',
            style: TextStyle(
              fontFamily: 'Silkscreen',
              color: Color(0xFF22C55E),
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          ...unlocked.map(
            (item) => Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(10),
              color: const Color(0xFF101722),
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
                  const SizedBox(height: 4),
                  Text(
                    item.summary,
                    style: const TextStyle(
                      color: Color(0xFFCBD5E1),
                      fontSize: 11.5,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildScratchpad() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final bool tight = constraints.maxHeight < 110;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Container(
                padding: EdgeInsets.all(tight ? 6 : 10),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.all(Radius.circular(9)),
                  color: const Color(0xFF101722),
                  border: Border.all(
                    color: const Color(0xFF334155),
                    width: 1.1,
                  ),
                ),
                child: TextField(
                  controller: _notesController,
                  maxLines: null,
                  expands: true,
                  textAlignVertical: TextAlignVertical.top,
                  onChanged: (_) {
                    if (_savedFeedback) {
                      setState(() => _savedFeedback = false);
                    }
                  },
                  cursorColor: const Color(0xFFF3A833),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12.5,
                    height: 1.4,
                  ),
                  decoration: const InputDecoration(
                    isCollapsed: true,
                    border: InputBorder.none,
                    hintText:
                        'Write IP plans, VLAN IDs, or router commands here...',
                    hintStyle: TextStyle(
                      color: Color(0xFF64748B),
                      fontSize: 12,
                    ),
                  ),
                ),
              ),
            ),
            if (!tight && _savedFeedback) ...[
              const SizedBox(height: 6),
              const Text(
                'NOTES SAVED',
                style: TextStyle(
                  fontFamily: 'Silkscreen',
                  color: NetTraceColors.cyan,
                  fontSize: 9.5,
                ),
              ),
            ],
            if (!tight) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: CyberButton(
                      label: 'CLEAR',
                      width: double.infinity,
                      height: 34,
                      variant: PixelButtonVariant.secondary,
                      showChevron: false,
                      onTap: () {
                        _notesController.clear();
                        NetTraceAppState.instance.saveScratchpad('');
                        setState(() => _savedFeedback = false);
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: CyberButton(
                      label: 'SAVE NOTES',
                      width: double.infinity,
                      height: 34,
                      variant: PixelButtonVariant.primary,
                      showChevron: false,
                      onTap: _saveNotes,
                    ),
                  ),
                ],
              ),
            ],
          ],
        );
      },
    );
  }
}

class _NoteTopicTile extends StatelessWidget {
  const _NoteTopicTile({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GamePressable(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6.5),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.all(Radius.circular(9)),
          color: selected ? const Color(0xFF141C2E) : const Color(0xFF0B1220),
          border: Border.all(
            color: selected ? const Color(0xFFF3A833) : const Color(0xFF2B3550),
            width: 1.3,
          ),
        ),
        child: Text(
          label,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontFamily: 'Silkscreen',
            color: selected ? const Color(0xFFF3A833) : const Color(0xFF94A3B8),
            fontSize: 8.5,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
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
    final chapters = state.highestCompletedChapters.clamp(0, 12);
    int maxBadges = 0;
    int maxLabs = 0;
    for (final slot in state.saveSlots.values) {
      if (slot.earnedBadges.length > maxBadges) {
        maxBadges = slot.earnedBadges.length;
      }
      if (slot.completedFieldLabs.length > maxLabs) {
        maxLabs = slot.completedFieldLabs.length;
      }
    }
    final rankTitle = chapters >= 9
        ? 'NET ARCHITECT'
        : chapters >= 6
        ? 'CCNA TECH'
        : chapters >= 3
        ? 'JR ADMIN'
        : 'TRAINEE';
    final cleanNick = state.nickname.trim().isEmpty
        ? 'PLAYER'
        : state.nickname.trim().toUpperCase();
    final initials = cleanNick.length >= 2
        ? cleanNick.substring(0, 2)
        : cleanNick;

    return _PixelModalShell(
      title: 'PLAYER PROFILE',
      maxWidth: 520,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Identity Summary Card
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: NetTraceColors.navyRaised,
                      borderRadius: const BorderRadius.all(Radius.circular(10)),
                      border: Border.all(color: NetTraceColors.rule, width: 1.5),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: NetTraceColors.amberFill,
                            borderRadius: const BorderRadius.all(
                              Radius.circular(8),
                            ),
                            border: Border.all(
                              color: NetTraceColors.gold,
                              width: 1.5,
                            ),
                          ),
                          child: Text(
                            initials,
                            style: NetTraceText.label(
                              size: 13,
                              color: NetTraceColors.gold,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                cleanNick,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: NetTraceText.label(
                                  size: 12.5,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                state.fullName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: NetTraceColors.body,
                                  fontSize: 11,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${state.isGuest ? 'Guest' : (state.isInstructor ? 'Instructor' : 'Student')}'
                                '${state.userAge != null ? ' • Age ${state.userAge}' : ''}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: NetTraceText.label(
                                  size: 8.5,
                                  color: state.isInstructor
                                      ? NetTraceColors.cyan
                                      : NetTraceColors.gold,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: state.isGuest
                                ? NetTraceColors.amberFill
                                : NetTraceColors.successFill,
                            borderRadius: const BorderRadius.all(
                              Radius.circular(6),
                            ),
                            border: Border.all(
                              color: state.isGuest
                                  ? NetTraceColors.gold
                                  : NetTraceColors.success,
                            ),
                          ),
                          child: Text(
                            state.isGuest ? 'OFFLINE' : 'CLOUD SYNC',
                            style: NetTraceText.label(
                              size: 8.5,
                              color: state.isGuest
                                  ? NetTraceColors.gold
                                  : NetTraceColors.success,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: _StatBox(
                          label: 'RANK',
                          value: rankTitle,
                          accent: NetTraceColors.gold,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _StatBox(
                          label: 'CHAPTERS',
                          value: '$chapters / 12',
                          accent: NetTraceColors.cyan,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _StatBox(
                          label: 'BADGES · LABS',
                          value: '$maxBadges · $maxLabs',
                          accent: NetTraceColors.success,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  // Identity Form Section
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: NetTraceColors.panelDeep,
                      borderRadius: const BorderRadius.all(Radius.circular(10)),
                      border: Border.all(
                        color: NetTraceColors.divider,
                        width: 1.5,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'ACCOUNT DETAILS',
                          style: NetTraceText.label(
                            size: 9,
                            color: NetTraceColors.cyan,
                            letterSpacing: 0.6,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'FULL NAME',
                          style: NetTraceText.label(
                            size: 9,
                            color: NetTraceColors.body,
                          ),
                        ),
                        const SizedBox(height: 4),
                        NetTraceInputField(
                          controller: _fullNameController,
                          hintText: 'First M. Last Name',
                          height: 38,
                          errorText: _fullNameError,
                          onChanged: (_) {
                            if (_fullNameError != null) {
                              setState(() => _fullNameError = null);
                            }
                          },
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'NICKNAME',
                          style: NetTraceText.label(
                            size: 9,
                            color: NetTraceColors.body,
                          ),
                        ),
                        const SizedBox(height: 4),
                        NetTraceInputField(
                          controller: _nicknameController,
                          hintText: '3 to 16 characters',
                          height: 38,
                          errorText: _nicknameError,
                          onChanged: (_) {
                            if (_nicknameError != null) {
                              setState(() => _nicknameError = null);
                            }
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (AuthService.instance.canLinkGitHub) ...[
                    if (!AuthService.instance.hasLinkedGitHub)
                      CyberButton(
                        label: _linkingGitHub ? 'CONNECTING...' : 'LINK GITHUB',
                        onTap: _linkingGitHub ? null : _linkGitHub,
                      ),
                    if (_gitHubStatus != null ||
                        AuthService.instance.hasLinkedGitHub)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                          _gitHubStatus ??
                              'GitHub is linked to your NetTrace account.',
                          style: const TextStyle(
                            color: NetTraceColors.success,
                            fontSize: 11.5,
                          ),
                        ),
                      ),
                    const SizedBox(height: 8),
                  ],
                  CyberButton(
                    label: 'SECURITY & PRIVACY',
                    width: double.infinity,
                    height: 36,
                    onTap: _signingOut ? null : _openSecurityPrivacy,
                  ),
                  if (_signOutError != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      _signOutError!,
                      style: const TextStyle(
                        color: NetTraceColors.danger,
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: CyberButton(
                  label: 'SIGN OUT',
                  width: double.infinity,
                  height: 38,
                  variant: PixelButtonVariant.secondary,
                  showChevron: false,
                  onTap: _linkingGitHub || _signingOut ? null : _signOut,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: CyberButton(
                  label: 'SAVE PROFILE',
                  width: double.infinity,
                  height: 38,
                  variant: PixelButtonVariant.primary,
                  showChevron: false,
                  onTap: _saveProfile,
                ),
              ),
            ],
          ),
        ],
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
  final TextEditingController _targetController = TextEditingController();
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
      debugPrint(
        'Could not open provider security settings: $error\n$stackTrace',
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Open your provider account security settings in a browser.',
          ),
        ),
      );
    }
  }

  @override
  void dispose() {
    _targetController.dispose();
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
        reportedPlayer: _targetController.text,
      );
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _submitted = true;
        _targetController.clear();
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
            runSpacing: 8,
            children: [
              NetTraceChip(
                label: 'Google account security',
                tone: NetTraceChipTone.cyan,
                onTap: () => _openCredentialSettings(
                  Uri.parse('https://myaccount.google.com/security'),
                ),
              ),
              NetTraceChip(
                label: 'GitHub account security',
                tone: NetTraceChipTone.cyan,
                onTap: () => _openCredentialSettings(
                  Uri.parse('https://github.com/settings/security'),
                ),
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
            controller: _targetController,
            enabled: signedIn && !_submitting && !_submitted,
            maxLength: 60,
            decoration: const InputDecoration(
              labelText: 'Player or target (optional)',
              hintText: 'Nickname or classroom code if reporting a player',
              counterText: '',
            ),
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
            Text(_error!, style: const TextStyle(color: NetTraceColors.danger)),
          if (_submitted)
            const Text(
              'Report sent. Thank you for helping protect NetTrace.',
              style: TextStyle(color: NetTraceColors.success),
            ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: NetTraceChip(
              label: _submitting
                  ? 'Sending...'
                  : _submitted
                  ? 'Report sent'
                  : 'Send report',
              tone: NetTraceChipTone.primary,
              onTap: !signedIn || _submitting || _submitted
                  ? null
                  : _submitReport,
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
                        borderRadius: BorderRadius.all(Radius.circular(9)),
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
                              color: NetTraceColors.cyan,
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
  const _StatBox({
    required this.label,
    required this.value,
    this.accent = NetTraceColors.cyan,
  });

  final String label;
  final String value;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
      decoration: BoxDecoration(
        borderRadius: const BorderRadius.all(Radius.circular(9)),
        color: NetTraceColors.navy,
        border: Border.all(color: NetTraceColors.rule, width: 1.5),
      ),
      child: Column(
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              maxLines: 1,
              style: const TextStyle(
                fontFamily: 'Silkscreen',
                color: NetTraceColors.muted,
                fontSize: 8.5,
              ),
            ),
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              maxLines: 1,
              style: TextStyle(
                fontFamily: 'Silkscreen',
                color: accent,
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 3. SETTINGS MODAL (Controls, Audio, Video, Account)
// ---------------------------------------------------------------------------
enum _SettingsCategory { all, controls, audio, video, account }

class _SettingsDialog extends StatefulWidget {
  const _SettingsDialog({this.guidedRouteEnabled, this.onGuidedRouteChanged});

  final bool? guidedRouteEnabled;
  final ValueChanged<bool>? onGuidedRouteChanged;

  @override
  State<_SettingsDialog> createState() => _SettingsDialogState();
}

class _SettingsDialogState extends State<_SettingsDialog> {
  _SettingsCategory _category = _SettingsCategory.all;
  bool _accountActionBusy = false;

  bool _showSection(_SettingsCategory section) =>
      _category == _SettingsCategory.all || _category == section;

  void _select(_SettingsCategory category) {
    setState(() => _category = category);
  }

  Future<void> _confirmResetAccount(BuildContext context) async {
    if (_accountActionBusy) return;
    final confirmed = await showGameDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: NetTraceColors.navyRaised,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: const BorderSide(color: NetTraceColors.gold, width: 1.5),
        ),
        title: Text(
          'RESET ACCOUNT PROGRESS?',
          style: NetTraceText.label(size: 12, color: NetTraceColors.gold),
        ),
        content: const Text(
          'This clears all campaign save slots, unlocked lesson notes, scratchpad text, sandbox topology, and leaderboard score. Your profile, role, and sign-in stay active.',
          style: TextStyle(color: NetTraceColors.body, fontSize: 12),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(false),
            child: const Text('CANCEL'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: NetTraceColors.gold,
              foregroundColor: const Color(0xFF090E1A),
            ),
            onPressed: () => Navigator.of(dialogCtx).pop(true),
            child: const Text('RESET PROGRESS'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _accountActionBusy = true);
    try {
      await PlayerDatabaseService.instance.resetAccountProgress();
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Account progress reset.'),
        ),
      );
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not reset progress: $error'),
          backgroundColor: const Color(0xFF7F1D1D),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _accountActionBusy = false);
      }
    }
  }

  Future<void> _confirmDeleteAccount(BuildContext context) async {
    if (_accountActionBusy) return;
    final confirmed = await showGameDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: NetTraceColors.navyRaised,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: const BorderSide(color: NetTraceColors.danger, width: 1.5),
        ),
        title: Text(
          'DELETE ACCOUNT FOREVER?',
          style: NetTraceText.label(size: 12, color: NetTraceColors.danger),
        ),
        content: const Text(
          'This permanently erases your profile, campaign save slots, sandbox presets, leaderboard entry, and classroom links from this device and Firestore. This action cannot be undone.',
          style: TextStyle(color: NetTraceColors.body, fontSize: 12),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(false),
            child: const Text('CANCEL'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: NetTraceColors.danger,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(dialogCtx).pop(true),
            child: const Text('DELETE ACCOUNT'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _accountActionBusy = true);
    try {
      final error = await AuthService.instance.deleteCurrentAccount();
      if (!context.mounted) return;
      if (error != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(error),
            backgroundColor: const Color(0xFF7F1D1D),
          ),
        );
        return;
      }
      Navigator.of(context)
          .pushNamedAndRemoveUntil('/login', (route) => false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Account deleted.')),
      );
    } finally {
      if (mounted) {
        setState(() => _accountActionBusy = false);
      }
    }
  }

  Widget _controlsSection(BuildContext context, NetTraceAppState state) {
    return _SettingsSection(
      icon: Icons.gamepad_outlined,
      title: 'CONTROLS',
      subtitle: 'Configure touch input and route guides',
      children: [
        _SettingRow(
          title: 'LEFT-HANDED CONTROLS',
          subtitle: 'Place the thumbstick on the right',
          trailing: NetTraceToggle(
            value: state.leftHandedControls,
            onTap: () => state.setLeftHandedControls(!state.leftHandedControls),
          ),
        ),
        _TouchSizeRow(
          value: state.touchControlScale,
          onChanged: state.setTouchControlScale,
        ),
        _SettingRow(
          title: 'TOUCH INPUT CHECK',
          subtitle: 'Test movement and action buttons',
          stackBelow: 380,
          trailing: NetTraceChip(
            label: 'TEST TOUCH CONTROLS',
            tone: NetTraceChipTone.cyan,
            onTap: () => showTouchControlTestModal(context),
          ),
        ),
        if (widget.guidedRouteEnabled != null &&
            widget.onGuidedRouteChanged != null)
          _GuidedRouteSetting(
            enabled: widget.guidedRouteEnabled!,
            onChanged: widget.onGuidedRouteChanged!,
          ),
      ],
    );
  }

  Widget _audioSection(NetTraceAppState state) {
    return _SettingsSection(
      icon: Icons.volume_up_outlined,
      title: 'AUDIO',
      subtitle: 'Adjust game volume levels',
      children: [
        _VolumeRow(
          label: 'MASTER VOLUME',
          value: state.masterVolume,
          onChanged: state.setMasterVolume,
        ),
        _VolumeRow(
          label: 'MUSIC VOLUME',
          value: state.musicVolume,
          onChanged: state.setMusicVolume,
        ),
        _SettingRow(
          title: 'IN-GAME MUSIC',
          subtitle: 'Music for gameplay and cutscenes',
          trailing: NetTraceToggle(
            value: state.inGameMusicEnabled,
            onTap: () => state.setInGameMusicEnabled(!state.inGameMusicEnabled),
          ),
        ),
        _VolumeRow(
          label: 'SFX VOLUME',
          value: state.sfxVolume,
          onChanged: state.setSfxVolume,
        ),
      ],
    );
  }

  Widget _videoSection(NetTraceAppState state) {
    return _SettingsSection(
      icon: Icons.display_settings_outlined,
      title: 'VIDEO',
      subtitle: 'Tune menu motion and shader effects',
      children: [
        _SettingRow(
          title: 'BACKGROUND MOTION',
          subtitle: 'Animate menu backgrounds',
          trailing: NetTraceToggle(
            value: state.backgroundMotion,
            onTap: () => state.setBackgroundMotion(!state.backgroundMotion),
          ),
        ),
        _SettingRow(
          title: 'SHADERS & BLOOM',
          subtitle: 'Render glow and lighting passes',
          trailing: NetTraceToggle(
            value: state.highQualityShaders,
            onTap: () => state.setHighQualityShaders(!state.highQualityShaders),
          ),
        ),
      ],
    );
  }

  Widget _accountSection(BuildContext context) {
    return _SettingsSection(
      icon: Icons.person_outline,
      title: 'ACCOUNT',
      subtitle: 'Manage cloud sync and session',
      children: [
        ValueListenableBuilder<PlayerSyncStatus>(
          valueListenable: PlayerDatabaseService.instance.syncStatus,
          builder: (context, status, _) {
            final (label, color) = switch (status) {
              PlayerSyncStatus.idle => (
                'WAITING FOR SAVE',
                NetTraceColors.muted,
              ),
              PlayerSyncStatus.syncing => (
                'SYNCING PROGRESS',
                NetTraceColors.cyan,
              ),
              PlayerSyncStatus.cloudSynced => (
                'CLOUD SAVE COMPLETE',
                NetTraceColors.success,
              ),
              PlayerSyncStatus.localOnly => (
                'SAVED ON THIS DEVICE',
                NetTraceColors.gold,
              ),
              PlayerSyncStatus.error => ('SAVE FAILED', NetTraceColors.danger),
            };
            final canRetry =
                (status == PlayerSyncStatus.localOnly &&
                    PlayerDatabaseService.instance.activeUid != null) ||
                status == PlayerSyncStatus.error;
            return _SettingRow(
              title: 'SAVE STATUS',
              subtitle: label,
              subtitleColor: color,
              trailing: canRetry
                  ? NetTraceChip(
                      label: 'RETRY',
                      tone: NetTraceChipTone.gold,
                      onTap: () =>
                          PlayerDatabaseService.instance.syncCurrentState(),
                    )
                  : const SizedBox.shrink(),
            );
          },
        ),
        _SettingRow(
          title: 'BACKUP & RECOVERY',
          subtitle: 'Export or restore progress as JSON',
          stackBelow: 380,
          trailing: Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              NetTraceChip(
                label: 'EXPORT',
                tone: NetTraceChipTone.cyan,
                onTap: () async {
                  final backup = PlayerDatabaseService.instance
                      .exportBackupJson();
                  await Clipboard.setData(ClipboardData(text: backup));
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Backup JSON copied to clipboard.'),
                    ),
                  );
                },
              ),
              NetTraceChip(
                label: 'RESTORE',
                tone: NetTraceChipTone.primary,
                onTap: () => showGameDialog<void>(
                  context: context,
                  builder: (_) => const _BackupRestoreDialog(),
                ),
              ),
            ],
          ),
        ),
        _SettingRow(
          title: 'NOTIFICATIONS',
          subtitle: 'Review classroom, sync, and security alerts',
          stackBelow: 380,
          trailing: NetTraceChip(
            label: 'OPEN',
            tone: NetTraceChipTone.cyan,
            onTap: () => showNotificationsModal(context),
          ),
        ),
        _SettingRow(
          title: 'SECURITY & PRIVACY',
          subtitle: 'View audit logs, credentials, and report issues',
          stackBelow: 380,
          trailing: NetTraceChip(
            label: 'VIEW',
            tone: NetTraceChipTone.gold,
            onTap: () => showGameDialog<void>(
              context: context,
              builder: (_) => const _SecurityPrivacyDialog(),
            ),
          ),
        ),
        _SettingRow(
          title: 'TERMS & CONDITIONS',
          subtitle: 'Read app rules and data policy',
          stackBelow: 380,
          trailing: NetTraceChip(
            label: 'READ',
            tone: NetTraceChipTone.cyan,
            onTap: () => showTermsAndConditionsModal(context),
          ),
        ),
        _SettingRow(
          title: 'RESET ACCOUNT',
          subtitle: 'Clear campaign saves, lessons, and sandbox progress',
          stackBelow: 380,
          trailing: NetTraceChip(
            key: const Key('settings_reset_account_button'),
            label: _accountActionBusy ? 'WORKING' : 'RESET',
            tone: NetTraceChipTone.gold,
            onTap: _accountActionBusy
                ? null
                : () => _confirmResetAccount(context),
          ),
        ),
        _SettingRow(
          title: 'DELETE ACCOUNT',
          subtitle: 'Erase account, cloud saves, and classroom data',
          stackBelow: 380,
          trailing: NetTraceChip(
            key: const Key('settings_delete_account_button'),
            label: _accountActionBusy ? 'WORKING' : 'DELETE',
            tone: NetTraceChipTone.danger,
            onTap: _accountActionBusy
                ? null
                : () => _confirmDeleteAccount(context),
          ),
        ),
        _SettingRow(
          title: 'SIGN OUT',
          subtitle: 'Return to the login screen',
          stackBelow: 380,
          trailing: NetTraceChip(
            label: 'LOG OUT',
            tone: NetTraceChipTone.danger,
            onTap: _accountActionBusy
                ? null
                : () async {
                    await AuthService.instance.signOut();
                    if (!context.mounted) return;
                    Navigator.of(context)
                        .pushNamedAndRemoveUntil('/login', (route) => false);
                  },
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = NetTraceAppState.instance;
    final double width = MediaQuery.of(context).size.width;
    final bool iconRail = width < 420;
    final double railWidth = iconRail ? 64.0 : (width < 520 ? 124.0 : 164.0);

    return Dialog.fullscreen(
      backgroundColor: NetTraceColors.backdrop,
      child: SafeArea(
        maintainBottomViewPadding: true,
        child: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [NetTraceColors.backdropTop, NetTraceColors.backdrop],
            ),
          ),
          child: Column(
            children: [
              _SettingsHeader(onClose: () => Navigator.of(context).pop()),
              // Flex keeps Row ancestor queries scoped to setting rows.
              Expanded(
                child: Flex(
                  direction: Axis.horizontal,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(
                      width: railWidth + 12,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(12, 12, 0, 12),
                        child: _SettingsRail(
                          selected: _category,
                          iconOnly: iconRail,
                          onSelect: _select,
                        ),
                      ),
                    ),
                    Expanded(
                      child: ListenableBuilder(
                        listenable: state,
                        builder: (context, _) {
                          final sections = <Widget>[
                            if (_showSection(_SettingsCategory.controls))
                              _controlsSection(context, state),
                            if (_showSection(_SettingsCategory.audio))
                              _audioSection(state),
                            if (_showSection(_SettingsCategory.video))
                              _videoSection(state),
                            if (_showSection(_SettingsCategory.account))
                              _accountSection(context),
                          ];
                          return SingleChildScrollView(
                            padding: const EdgeInsets.fromLTRB(12, 12, 12, 16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                for (var i = 0; i < sections.length; i++) ...[
                                  if (i > 0) const SizedBox(height: 12),
                                  sections[i],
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

class _SettingsHeader extends StatelessWidget {
  const _SettingsHeader({required this.onClose});

  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 50),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: const BoxDecoration(
        color: NetTraceColors.panel,
        border: Border(
          bottom: BorderSide(color: NetTraceColors.rule, width: 2),
        ),
      ),
      child: Row(
        children: [
          Semantics(
            button: true,
            label: 'Back',
            excludeSemantics: true,
            child: GamePressable(
              onTap: onClose,
              child: const CustomPaint(
                painter: PixelChamferPainter(
                  fillColor: NetTraceColors.navy,
                  borderColor: NetTraceColors.slate,
                  notchSize: 2,
                  borderWidth: 1.5,
                ),
                child: SizedBox(
                  width: 36,
                  height: 32,
                  child: Icon(
                    Icons.chevron_left,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Text(
              'SETTINGS',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: 'Silkscreen',
                color: NetTraceColors.gold,
                fontSize: 14,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.8,
              ),
            ),
          ),
          const SizedBox(width: 8),
          NetTraceChip(
            label: 'DONE',
            tone: NetTraceChipTone.primary,
            onTap: onClose,
          ),
        ],
      ),
    );
  }
}

class _SettingsRail extends StatelessWidget {
  const _SettingsRail({
    required this.selected,
    required this.onSelect,
    required this.iconOnly,
  });

  final _SettingsCategory selected;
  final ValueChanged<_SettingsCategory> onSelect;
  final bool iconOnly;

  Widget _tab(IconData icon, String label, _SettingsCategory category) {
    return _SettingsNavTab(
      icon: icon,
      label: label,
      selected: selected == category,
      iconOnly: iconOnly,
      onTap: () => onSelect(category),
    );
  }

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: const PixelChamferPainter(
        fillColor: NetTraceColors.panel,
        borderColor: NetTraceColors.slateSoft,
        notchSize: 3,
        borderWidth: 2,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(9),
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
          children: [
            _tab(Icons.tune, 'All', _SettingsCategory.all),
            _SettingsNavGroup(label: 'Controls', iconOnly: iconOnly),
            _tab(Icons.gamepad_outlined, 'Touch', _SettingsCategory.controls),
            _SettingsNavGroup(label: 'General', iconOnly: iconOnly),
            _tab(Icons.volume_up_outlined, 'Audio', _SettingsCategory.audio),
            _tab(
              Icons.display_settings_outlined,
              'Video',
              _SettingsCategory.video,
            ),
            _tab(Icons.person_outline, 'Account', _SettingsCategory.account),
          ],
        ),
      ),
    );
  }
}

class _SettingsNavGroup extends StatelessWidget {
  const _SettingsNavGroup({required this.label, required this.iconOnly});

  final String label;
  final bool iconOnly;

  @override
  Widget build(BuildContext context) {
    if (iconOnly) {
      return const Padding(
        padding: EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        child: Divider(height: 1, thickness: 1, color: NetTraceColors.divider),
      );
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 12, 8, 4),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          fontFamily: 'Silkscreen',
          color: NetTraceColors.mutedDeep,
          fontSize: 8,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.6,
        ),
      ),
    );
  }
}

class _SettingsNavTab extends StatelessWidget {
  const _SettingsNavTab({
    required this.icon,
    required this.label,
    required this.selected,
    required this.iconOnly,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final bool iconOnly;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Color accent = selected ? NetTraceColors.gold : NetTraceColors.muted;
    final iconWidget = Icon(icon, size: 16, color: accent);

    final tab = Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: GamePressable(
        onTap: onTap,
        child: AnimatedContainer(
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 120),
          padding: EdgeInsets.symmetric(
            horizontal: iconOnly ? 0 : 10,
            vertical: 9,
          ),
          decoration: BoxDecoration(
            color: selected ? NetTraceColors.navyRaised : Colors.transparent,
            borderRadius: BorderRadius.circular(9),
            border: Border.all(
              color: selected ? NetTraceColors.gold : Colors.transparent,
              width: 1.5,
            ),
          ),
          child: iconOnly
              ? Center(child: iconWidget)
              : Row(
                  children: [
                    iconWidget,
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'Silkscreen',
                          color: selected
                              ? Colors.white
                              : const Color(0xFFCBD5E1),
                          fontSize: 10,
                          fontWeight: selected
                              ? FontWeight.w700
                              : FontWeight.w400,
                        ),
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: iconOnly ? Tooltip(message: label, child: tab) : tab,
    );
  }
}

/// Rounded panel that groups the rows of one settings category.
class _SettingsSection extends StatelessWidget {
  const _SettingsSection({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.children,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: const PixelChamferPainter(
        fillColor: NetTraceColors.panel,
        borderColor: NetTraceColors.slateSoft,
        notchSize: 3,
        borderWidth: 2,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 1),
                  child: Icon(icon, size: 16, color: NetTraceColors.gold),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontFamily: 'Silkscreen',
                          color: NetTraceColors.gold,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.6,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: const TextStyle(
                          color: NetTraceColors.muted,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 2, thickness: 2, color: NetTraceColors.rule),
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0)
              const Divider(
                height: 1,
                thickness: 1,
                indent: 14,
                endIndent: 14,
                color: NetTraceColors.divider,
              ),
            children[i],
          ],
        ],
      ),
    );
  }
}

/// Title and subtitle on the left, control on the right. The control moves
/// below the text when the row is narrower than [stackBelow].
class _SettingRow extends StatelessWidget {
  const _SettingRow({
    required this.title,
    required this.subtitle,
    required this.trailing,
    this.subtitleColor = NetTraceColors.muted,
    this.stackBelow = 0,
  });

  final String title;
  final String subtitle;
  final Widget trailing;
  final Color subtitleColor;
  final double stackBelow;

  @override
  Widget build(BuildContext context) {
    final text = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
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
        const SizedBox(height: 3),
        Text(subtitle, style: TextStyle(color: subtitleColor, fontSize: 11)),
      ],
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final bool stacked = constraints.maxWidth < stackBelow;
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          child: stacked
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [text, const SizedBox(height: 8), trailing],
                )
              : Row(
                  children: [
                    Expanded(child: text),
                    const SizedBox(width: 12),
                    trailing,
                  ],
                ),
        );
      },
    );
  }
}

class _GuidedRouteSetting extends StatefulWidget {
  const _GuidedRouteSetting({required this.enabled, required this.onChanged});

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
    return _SettingRow(
      title: 'SHOW GUIDED ROUTE',
      subtitle: 'Draw the campus path to your next goal',
      trailing: NetTraceToggle(value: _enabled, onTap: _toggle),
    );
  }
}

class _TouchSizeRow extends StatelessWidget {
  const _TouchSizeRow({required this.value, required this.onChanged});

  final double value;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final String percent = '${(value * 100).round()}%';

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 11, 14, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'TOUCH CONTROL SIZE',
                  style: TextStyle(
                    fontFamily: 'Silkscreen',
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                percent,
                style: const TextStyle(
                  fontFamily: 'Silkscreen',
                  color: NetTraceColors.gold,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          const Text(
            'Scale the thumbstick and action buttons',
            style: TextStyle(color: NetTraceColors.muted, fontSize: 11),
          ),
          const SizedBox(height: 4),
          Semantics(
            label: 'Touch control size',
            value: percent,
            slider: true,
            child: SliderTheme(
              data: SliderTheme.of(context).copyWith(
                trackHeight: 6,
                trackShape: const RoundedRectSliderTrackShape(),
                activeTrackColor: NetTraceColors.cyan,
                inactiveTrackColor: const Color(0xFF1E293B),
                activeTickMarkColor: const Color(0xFF0B3A52),
                inactiveTickMarkColor: NetTraceColors.slateSoft,
                thumbShape: const _SettingsSliderThumb(),
                overlayShape: SliderComponentShape.noOverlay,
                valueIndicatorColor: NetTraceColors.navy,
                valueIndicatorTextStyle: const TextStyle(
                  fontFamily: 'Silkscreen',
                  color: NetTraceColors.gold,
                  fontSize: 10,
                ),
              ),
              child: Slider(
                value: value,
                min: 0.8,
                max: 1.3,
                divisions: 5,
                label: percent,
                onChanged: onChanged,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SettingsSliderThumb extends SliderComponentShape {
  const _SettingsSliderThumb();

  @override
  Size getPreferredSize(bool isEnabled, bool isDiscrete) => const Size(18, 24);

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
    final rrect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: center, width: 16, height: 22),
      const Radius.circular(5),
    );
    canvas.drawRRect(
      rrect.shift(const Offset(0, 2)),
      Paint()
        ..color = const Color(0x66000000)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
    );
    canvas.drawRRect(rrect, Paint()..color = NetTraceColors.gold);
    canvas.drawRRect(
      rrect,
      Paint()
        ..color = NetTraceColors.panel
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }
}

class _VolumeRow extends StatelessWidget {
  const _VolumeRow({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final double value;
  final ValueChanged<double> onChanged;

  void _setBlocks(int blocks) => onChanged((blocks / 10.0).clamp(0.0, 1.0));

  @override
  Widget build(BuildContext context) {
    final int activeBlocks = (value * 10).round().clamp(0, 10);
    final String percent = '${activeBlocks * 10}%';

    return Semantics(
      label: label,
      value: percent,
      increasedValue: '${(activeBlocks + 1).clamp(0, 10) * 10}%',
      decreasedValue: '${(activeBlocks - 1).clamp(0, 10) * 10}%',
      onIncrease: () => _setBlocks(activeBlocks + 1),
      onDecrease: () => _setBlocks(activeBlocks - 1),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    label,
                    style: const TextStyle(
                      fontFamily: 'Silkscreen',
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  percent,
                  style: const TextStyle(
                    fontFamily: 'Silkscreen',
                    color: NetTraceColors.gold,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            LayoutBuilder(
              builder: (context, constraints) {
                final bool compact = constraints.maxWidth < 190;
                final double gap = compact ? 2 : 4;
                return Row(
                  children: [
                    if (!compact) ...[
                      _SettingsStepButton(
                        symbol: '-',
                        semanticLabel: 'Lower $label',
                        onTap: () => _setBlocks(activeBlocks - 1),
                      ),
                      const SizedBox(width: 8),
                    ],
                    Expanded(
                      child: Row(
                        children: List.generate(10, (index) {
                          final bool filled = index < activeBlocks;
                          return Expanded(
                            child: GamePressable(
                              onTap: () => _setBlocks(index + 1),
                              child: Container(
                                height: 20,
                                margin: EdgeInsets.only(
                                  right: index < 9 ? gap : 0,
                                ),
                                decoration: BoxDecoration(
                                  color: filled
                                      ? NetTraceColors.cyan
                                      : NetTraceColors.panelDeep,
                                  borderRadius: BorderRadius.circular(4),
                                  border: Border.all(
                                    color: filled
                                        ? NetTraceColors.cyanSoft
                                        : NetTraceColors.slateSoft,
                                    width: 1.5,
                                  ),
                                ),
                              ),
                            ),
                          );
                        }),
                      ),
                    ),
                    if (!compact) ...[
                      const SizedBox(width: 8),
                      _SettingsStepButton(
                        symbol: '+',
                        semanticLabel: 'Raise $label',
                        onTap: () => _setBlocks(activeBlocks + 1),
                      ),
                    ],
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _SettingsStepButton extends StatelessWidget {
  const _SettingsStepButton({
    required this.symbol,
    required this.semanticLabel,
    required this.onTap,
  });

  final String symbol;
  final String semanticLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: semanticLabel,
      excludeSemantics: true,
      child: GamePressable(
        onTap: onTap,
        child: CustomPaint(
          painter: const PixelChamferPainter(
            fillColor: NetTraceColors.navy,
            borderColor: NetTraceColors.slate,
            notchSize: 2,
            borderWidth: 1.5,
          ),
          child: SizedBox(
            width: 30,
            height: 28,
            child: Center(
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
          ),
        ),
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
                color: NetTraceColors.cyan,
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
                      color: NetTraceColors.cyan,
                      fontSize: 10,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Wrap(
                      alignment: WrapAlignment.end,
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        NetTraceChip(
                          label: 'MARK ALL READ',
                          tone: NetTraceChipTone.cyan,
                          onTap: service.unreadNotificationCount == 0
                              ? null
                              : service.markAllNotificationsRead,
                        ),
                        NetTraceChip(
                          label: 'CLEAR',
                          tone: NetTraceChipTone.danger,
                          onTap: items.isEmpty
                              ? null
                              : service.clearNotifications,
                        ),
                      ],
                    ),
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
                        separatorBuilder: (_, _) =>
                            const Divider(height: 1, color: Color(0xFF1E2C44)),
                        itemBuilder: (context, index) {
                          final item = items[index];
                          final accent = switch (item.category) {
                            'security' => const Color(0xFFF3A833),
                            'classroom' => NetTraceColors.cyan,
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
      child: ListView(
        children: [
          const Text(
            'Export your progress and settings as JSON, or paste a saved backup to recover progress.',
            style: TextStyle(color: Color(0xFFCBD5E1), fontSize: 11.5),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 110,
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
                contentPadding: EdgeInsets.all(12),
              ),
            ),
          ),
          if (_status != null) ...[
            const SizedBox(height: 8),
            Text(
              _status!,
              style: TextStyle(
                color: _isError
                    ? NetTraceColors.danger
                    : NetTraceColors.success,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: CyberButton(
                  label: 'EXPORT JSON',
                  width: double.infinity,
                  height: 36,
                  variant: PixelButtonVariant.secondary,
                  showChevron: false,
                  onTap: _busy ? null : _export,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: CyberButton(
                  label: _busy ? 'RESTORING...' : 'RESTORE',
                  width: double.infinity,
                  height: 36,
                  variant: PixelButtonVariant.primary,
                  showChevron: false,
                  onTap: _busy ? null : _restore,
                ),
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
      '1. ACCEPTANCE & EDUCATIONAL PURPOSE',
      'NetTrace is an educational networking game designed to teach CCNA concepts including cabling, IPv4/IPv6 addressing, Cisco IOS CLI, VLANs, routing, OSPF, NAT, ACLs, and troubleshooting. All routers, switches, servers, and CLI prompts are simulated inside the app and do not modify real network hardware.',
    ),
    (
      '2. AGE REQUIREMENT (14 YEARS MINIMUM)',
      'You must be at least 14 years old to register an account, sign in, or use NetTrace. Users under 14 are not permitted to create accounts or submit data. Accounts registered by users under 14 may be suspended or deleted.',
    ),
    (
      '3. ACCOUNTS, ROLES, GUEST MODE & FIREBASE CLOUD SAVES',
      'Guest sessions keep progress on your device only. Signing in with Google or GitHub lets you choose an account role (Student or Instructor) and syncs your profile, age confirmation, exact campaign save slots, study notes, and settings to Firebase Firestore.',
    ),
    (
      '4. CLASSROOMS & INSTRUCTOR MODE',
      'Only Instructor accounts may access Instructor Mode to create classrooms, publish tasks, and grade student attempts. Student accounts can join classrooms with a valid class code and submit work, and do not have access to Instructor Mode.',
    ),
    (
      '5. ACCEPTABLE USE & FAIR PLAY',
      'Use NetTrace for learning and practice. You agree not to harass other players or instructors, cheat on classroom assessments, exploit bugs, tamper with save files, or submit false reports.',
    ),
    (
      '6. PRIVACY, DATA & ACTIVITY LOGS',
      'NetTrace does not store your Google or GitHub password. For signed-in accounts, the app records profile details, role selection, age verification, and account activity logs in Firebase Firestore (users and userActivityLogs) to protect account security and support moderation. Do not enter real passwords or private keys in nicknames, study notes, or answers.',
    ),
    (
      '7. PLAYER REPORTING & ADMIN MODERATION',
      'Players can submit misconduct, cheating, bug, or security reports through the in-app Report tool. Authorized NetTrace administrators review reports and monitor platform activity to keep classrooms and player data safe.',
    ),
    (
      '8. ACCOUNT SUSPENSION, RESET & DELETION',
      'You can reset your game progress or permanently delete your account and cloud save data at any time from Settings > Account. Administrators may also suspend, ban, or delete accounts that violate these terms.',
    ),
    (
      '9. GAME UPDATES & NOTIFICATIONS',
      'NetTrace delivers release notes, maintenance alerts, and upcoming update notices through Firebase (gameUpdates) in the in-app Notifications panel. Features, game balance, and these terms may change in future versions.',
    ),
    (
      '10. AVAILABILITY & BACKUPS',
      'NetTrace is provided "as is" for educational use. Use the Backup & Recovery tool in Settings if you want an extra JSON copy of your local progress. By signing in, continuing as Guest, or tapping Accept, you confirm you are 14+ and agree to these Terms & Conditions.',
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
            'Terms Version 1.3 | NetTrace ${AppReleaseInfo.displayVersion} - Users must be 14+ and agree to these terms before signing in or continuing as Guest.',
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
