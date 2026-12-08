import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:nettrace_development/services/admin_service.dart';
import 'package:nettrace_development/services/game_updates_service.dart';
import 'package:nettrace_development/services/security_report_service.dart';
import 'package:nettrace_development/widget/game_pressable.dart';
import 'package:nettrace_development/widget/game_transitions.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  static const _bg = Color(0xFF090E1A);
  static const _surface = Color(0xFF10182B);
  static const _surfaceAlt = Color(0xFF152038);
  static const _border = Color(0xFF2B3B56);
  static const _amber = Color(0xFFF3A833);
  static const _cyan = Color(0xFF38E8FF);
  static const _green = Color(0xFF22C55E);
  static const _red = Color(0xFFEF4444);
  static const _muted = Color(0xFF94A3B8);

  int _tabIndex = 0; // 0: Summary, 1: Players, 2: Updates, 3: Reports, 4: Logs
  bool _loading = true;
  bool _authorized = false;
  String? _error;
  AdminDashboardSnapshot? _snapshot;

  // Player & log search
  final TextEditingController _playerSearchCtrl = TextEditingController();
  final TextEditingController _logSearchCtrl = TextEditingController();

  // Publish update form
  final TextEditingController _versionCtrl = TextEditingController(
    text: AppReleaseInfo.displayVersion,
  );
  final TextEditingController _titleCtrl = TextEditingController();
  final TextEditingController _summaryCtrl = TextEditingController();
  String _updateKind = 'release';
  bool _publishing = false;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _playerSearchCtrl.dispose();
    _logSearchCtrl.dispose();
    _versionCtrl.dispose();
    _titleCtrl.dispose();
    _summaryCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final isAdmin = await AdminService.instance.isCurrentUserAdmin();
      if (!isAdmin) {
        if (!mounted) return;
        setState(() {
          _authorized = false;
          _loading = false;
        });
        return;
      }
      final snap = await AdminService.instance.fetchDashboard();
      if (!mounted) return;
      setState(() {
        _authorized = true;
        _snapshot = snap;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = 'Failed to load admin data: $error';
        _loading = false;
      });
    }
  }

  void _snack(String message, {bool error = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: error ? const Color(0xFF7F1D1D) : _surfaceAlt,
      ),
    );
  }

  Future<void> _moderatePlayer(
    AdminPlayerRecord player, {
    required String action,
  }) async {
    if (action == 'restore') {
      try {
        await AdminService.instance.restorePlayer(player.uid);
        _snack('Restored ${player.nickname} to active status.');
        await _loadData();
      } catch (e) {
        _snack('Could not restore player: $e', error: true);
      }
      return;
    }

    if (action == 'delete') {
      final confirmed = await showGameDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: _surface,
          title: const Text(
            'DELETE ACCOUNT',
            style: TextStyle(
              fontFamily: 'Silkscreen',
              color: _red,
              fontSize: 13,
            ),
          ),
          content: Text(
            'Delete Firestore profile and save slots for ${player.nickname} (${player.email.isEmpty ? player.uid : player.email})? This cannot be undone.',
            style: const TextStyle(color: Colors.white, fontSize: 12),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('CANCEL', style: TextStyle(color: _muted)),
            ),
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('DELETE', style: TextStyle(color: _red)),
            ),
          ],
        ),
      );
      if (confirmed != true) return;
      try {
        await AdminService.instance.deletePlayerAccount(player.uid);
        _snack('Deleted account data for ${player.nickname}.');
        await _loadData();
      } catch (e) {
        _snack('Delete failed: $e', error: true);
      }
      return;
    }

    final result = await showGameDialog<({String reason, int days})>(
      context: context,
      builder: (_) => _ModerateReasonDialog(
        playerNickname: player.nickname,
        action: action,
      ),
    );
    if (result == null) return;
    final reason = result.reason;
    final days = result.days;

    try {
      if (action == 'ban') {
        await AdminService.instance.banPlayer(
          uid: player.uid,
          reason: reason.isEmpty ? 'Violation of NetTrace rules.' : reason,
        );
        _snack('Banned ${player.nickname}.');
      } else {
        await AdminService.instance.suspendPlayer(
          uid: player.uid,
          reason: reason.isEmpty ? 'Temporary account suspension.' : reason,
          durationDays: days,
        );
        _snack('Suspended ${player.nickname} for $days days.');
      }
      await _loadData();
    } catch (e) {
      _snack('Moderation action failed: $e', error: true);
    }
  }

  Future<void> _publishUpdate() async {
    final title = _titleCtrl.text.trim();
    final summary = _summaryCtrl.text.trim();
    final version = _versionCtrl.text.trim();
    if (title.isEmpty || summary.isEmpty) {
      _snack('Enter both a title and summary for the update.', error: true);
      return;
    }
    setState(() => _publishing = true);
    try {
      await AdminService.instance.publishUpdate(
        version: version,
        title: title,
        summary: summary,
        kind: _updateKind,
      );
      _titleCtrl.clear();
      _summaryCtrl.clear();
      _snack('Published update notification to Firebase.');
      await _loadData();
    } catch (e) {
      _snack('Could not publish update: $e', error: true);
    } finally {
      if (mounted) setState(() => _publishing = false);
    }
  }

  Future<void> _deleteUpdate(GameUpdateEntry entry) async {
    try {
      await AdminService.instance.deleteUpdate(entry.id);
      _snack('Removed update ${entry.version}.');
      await _loadData();
    } catch (e) {
      _snack('Could not remove update: $e', error: true);
    }
  }

  Future<void> _seedGitUpdates() async {
    setState(() => _publishing = true);
    try {
      final count = await AdminService.instance.seedGitReleaseUpdates();
      _snack('Synced $count git release updates to Firebase.');
      await _loadData();
    } catch (e) {
      _snack('Could not seed git updates: $e', error: true);
    } finally {
      if (mounted) setState(() => _publishing = false);
    }
  }

  Future<void> _setReportStatus(PlayerReportRecord report, String status) async {
    try {
      await AdminService.instance.updateReportStatus(report.id, status);
      _snack('Marked report as ${status.toUpperCase()}.');
      await _loadData();
    } catch (e) {
      _snack('Could not update report: $e', error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool keyboardOpen = MediaQuery.of(context).viewInsets.bottom > 60;
    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: Column(
          children: [
            if (!keyboardOpen) _buildHeader(),
            if (!keyboardOpen && !_loading && _authorized && _snapshot != null)
              _buildTabBar(),
            Expanded(child: _buildBody()),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: const BoxDecoration(
        color: _surface,
        border: Border(bottom: BorderSide(color: _border, width: 1.5)),
      ),
      child: Row(
        children: [
          GamePressable(
            onTap: () => Navigator.of(context).pop(),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: _surfaceAlt,
                border: Border.all(color: _border),
              ),
              child: const Text(
                'BACK',
                style: TextStyle(
                  fontFamily: 'Silkscreen',
                  color: Colors.white,
                  fontSize: 10,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          const Icon(Icons.admin_panel_settings, color: _amber, size: 20),
          const SizedBox(width: 8),
          const Expanded(
            child: Text(
              'NETTRACE ADMIN DASHBOARD',
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: 'Silkscreen',
                color: _amber,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFF0D2036),
              border: Border.all(color: _cyan),
            ),
            child: const Text(
              AppReleaseInfo.displayVersion,
              style: TextStyle(
                fontFamily: 'Silkscreen',
                color: _cyan,
                fontSize: 9.5,
              ),
            ),
          ),
          const SizedBox(width: 8),
          GamePressable(
            onTap: _loading ? null : _loadData,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: _surfaceAlt,
                border: Border.all(color: _amber),
              ),
              child: const Text(
                'REFRESH',
                style: TextStyle(
                  fontFamily: 'Silkscreen',
                  color: _amber,
                  fontSize: 9.5,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabBar() {
    final snap = _snapshot!;
    final tabs = [
      'SUMMARY',
      'PLAYERS (${snap.totalPlayers})',
      'UPDATES (${snap.updates.length})',
      'REPORTS (${snap.openReports})',
      'LOGS (${snap.activityLogs.length})',
    ];
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      color: const Color(0xFF0C1424),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: List.generate(tabs.length, (i) {
            final active = _tabIndex == i;
            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: GamePressable(
                key: Key('admin_tab_$i'),
                onTap: () => setState(() => _tabIndex = i),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: active ? _surfaceAlt : _surface,
                    border: Border.all(
                      color: active ? _amber : _border,
                      width: 1.5,
                    ),
                  ),
                  child: Text(
                    tabs[i],
                    style: TextStyle(
                      fontFamily: 'Silkscreen',
                      color: active ? _amber : _muted,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            );
          }),
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(
        child: CircularProgressIndicator(color: _amber),
      );
    }
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            _error!,
            style: const TextStyle(color: _red, fontSize: 13),
            textAlign: TextAlign.center,
          ),
        ),
      );
    }
    if (!_authorized) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Admin access required. Sign in with an authorized NetTrace admin account.',
            style: TextStyle(color: _muted, fontSize: 13),
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    final snap = _snapshot!;
    return switch (_tabIndex) {
      0 => _buildSummaryTab(snap),
      1 => _buildPlayersTab(snap),
      2 => _buildUpdatesTab(snap),
      3 => _buildReportsTab(snap),
      _ => _buildLogsTab(snap),
    };
  }

  Widget _buildSummaryTab(AdminDashboardSnapshot snap) {
    final buckets = snap.chapterBuckets;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              _kpiCard('PLAYERS', '${snap.totalPlayers}', _cyan),
              _kpiCard('ACTIVE', '${snap.activePlayers}', _green),
              _kpiCard('SUSPENDED', '${snap.suspendedPlayers}', _amber),
              _kpiCard('BANNED', '${snap.bannedPlayers}', _red),
              _kpiCard('INSTRUCTORS', '${snap.totalInstructors}', _cyan),
              _kpiCard('POSTED TASKS', '${snap.totalInstructorTasks}', _amber),
              _kpiCard('OPEN REPORTS', '${snap.openReports}', _red),
              _kpiCard('UPDATES', '${snap.updates.length}', _green),
            ],
          ),
          const SizedBox(height: 16),
          LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth >= 640;
              final platformChart = _chartCard(
                title: 'PLATFORM ACTIVITY SUMMARY',
                bars: [
                  _BarDatum('Players', snap.totalPlayers, _cyan),
                  _BarDatum('Instructors', snap.totalInstructors, _green),
                  _BarDatum('Tasks', snap.totalInstructorTasks, _amber),
                  _BarDatum('Reports', snap.reports.length, _red),
                  _BarDatum('Updates', snap.updates.length, const Color(0xFF818CF8)),
                ],
              );
              final progressChart = _chartCard(
                title: 'PLAYER CHAPTER PROGRESS',
                bars: [
                  _BarDatum('Ch 1-3', buckets[0], _cyan),
                  _BarDatum('Ch 4-6', buckets[1], _amber),
                  _BarDatum('Ch 7-9', buckets[2], const Color(0xFF818CF8)),
                  _BarDatum('Ch 10-12', buckets[3], _green),
                ],
              );
              if (wide) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: platformChart),
                    const SizedBox(width: 12),
                    Expanded(child: progressChart),
                  ],
                );
              }
              return Column(
                children: [
                  platformChart,
                  const SizedBox(height: 12),
                  progressChart,
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _kpiCard(String label, String value, Color accent) {
    return Container(
      width: 146,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: _surface,
        border: Border.all(color: _border, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontFamily: 'Silkscreen',
              color: _muted,
              fontSize: 9,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              fontFamily: 'Silkscreen',
              color: accent,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _chartCard({required String title, required List<_BarDatum> bars}) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _surface,
        border: Border.all(color: _border, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontFamily: 'Silkscreen',
              color: _amber,
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 165,
            width: double.infinity,
            child: CustomPaint(
              painter: _SummaryBarChartPainter(bars: bars),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: bars
                .map(
                  (b) => Expanded(
                    child: Column(
                      children: [
                        Text(
                          '${b.value}',
                          style: TextStyle(
                            fontFamily: 'Silkscreen',
                            color: b.color,
                            fontSize: 10,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          b.label,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: _muted,
                            fontSize: 10,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
                .toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildPlayersTab(AdminDashboardSnapshot snap) {
    final query = _playerSearchCtrl.text.trim().toLowerCase();
    final filtered = snap.players.where((p) {
      if (query.isEmpty) return true;
      return p.nickname.toLowerCase().contains(query) ||
          p.fullName.toLowerCase().contains(query) ||
          p.email.toLowerCase().contains(query) ||
          p.uid.toLowerCase().contains(query);
    }).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
      children: [
        TextField(
          controller: _playerSearchCtrl,
          onChanged: (_) => setState(() {}),
          style: const TextStyle(color: Colors.white, fontSize: 12),
          decoration: const InputDecoration(
            hintText: 'Search player by nickname, name, email, or UID',
            hintStyle: TextStyle(color: _muted, fontSize: 11.5),
            prefixIcon: Icon(Icons.search, color: _muted, size: 18),
            filled: true,
            fillColor: _surface,
            isDense: true,
            enabledBorder: OutlineInputBorder(
              borderSide: BorderSide(color: _border),
            ),
            focusedBorder: OutlineInputBorder(
              borderSide: BorderSide(color: _amber),
            ),
          ),
        ),
        const SizedBox(height: 8),
        if (filtered.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: Center(
              child: Text(
                'No matching players found.',
                style: TextStyle(color: _muted, fontSize: 12),
              ),
            ),
          )
        else
          for (final p in filtered)
            _buildPlayerCard(p),
      ],
    );
  }

  Widget _buildPlayerCard(AdminPlayerRecord p) {
    final statusColor = p.isBanned
        ? _red
        : (p.isSuspended ? _amber : _green);
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: _surface,
        border: Border.all(color: _border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${p.nickname}${p.fullName.isNotEmpty ? " (${p.fullName})" : ""}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 7,
                  vertical: 3,
                ),
                decoration: BoxDecoration(
                  border: Border.all(color: statusColor),
                ),
                child: Text(
                  p.accountStatus.toUpperCase(),
                  style: TextStyle(
                    fontFamily: 'Silkscreen',
                    color: statusColor,
                    fontSize: 8.5,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '${p.email.isEmpty ? p.uid : p.email} | Ch.${p.chapterIndex + 1} | ${p.saveSlotCount} save(s)',
            style: const TextStyle(color: _muted, fontSize: 11),
          ),
          if (p.statusReason.isNotEmpty) ...[
            const SizedBox(height: 3),
            Text(
              'Reason: ${p.statusReason}',
              style: TextStyle(
                color: statusColor,
                fontSize: 11,
              ),
            ),
          ],
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              if (!p.isActive)
                _actionChip(
                  'RESTORE',
                  _green,
                  () => _moderatePlayer(p, action: 'restore'),
                ),
              if (!p.isSuspended)
                _actionChip(
                  'SUSPEND',
                  _amber,
                  () => _moderatePlayer(p, action: 'suspend'),
                ),
              if (!p.isBanned)
                _actionChip(
                  'BAN',
                  _red,
                  () => _moderatePlayer(p, action: 'ban'),
                ),
              _actionChip(
                'DELETE',
                _red,
                () => _moderatePlayer(p, action: 'delete'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildUpdatesTab(AdminDashboardSnapshot snap) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: _surface,
              border: Border.all(color: _border, width: 1.5),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'PUBLISH UPDATE NOTIFICATION',
                  style: TextStyle(
                    fontFamily: 'Silkscreen',
                    color: _amber,
                    fontSize: 10.5,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    SizedBox(
                      width: 140,
                      child: TextField(
                        controller: _versionCtrl,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Version',
                          labelStyle: TextStyle(color: _muted, fontSize: 11),
                          isDense: true,
                          enabledBorder: OutlineInputBorder(
                            borderSide: BorderSide(color: _border),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderSide: BorderSide(color: _amber),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Wrap(
                        spacing: 6,
                        children: [
                          ('release', 'RELEASE'),
                          ('upcoming', 'UPCOMING'),
                          ('maintenance', 'MAINTENANCE'),
                        ].map((entry) {
                          final active = _updateKind == entry.$1;
                          return ChoiceChip(
                            label: Text(entry.$2),
                            selected: active,
                            onSelected: (_) =>
                                setState(() => _updateKind = entry.$1),
                          );
                        }).toList(),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _titleCtrl,
                  style: const TextStyle(color: Colors.white, fontSize: 12),
                  decoration: const InputDecoration(
                    labelText: 'Update title',
                    labelStyle: TextStyle(color: _muted, fontSize: 11),
                    isDense: true,
                    enabledBorder: OutlineInputBorder(
                      borderSide: BorderSide(color: _border),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderSide: BorderSide(color: _amber),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _summaryCtrl,
                  maxLines: 3,
                  style: const TextStyle(color: Colors.white, fontSize: 12),
                  decoration: const InputDecoration(
                    labelText: 'Patch notes or upcoming update details',
                    labelStyle: TextStyle(color: _muted, fontSize: 11),
                    enabledBorder: OutlineInputBorder(
                      borderSide: BorderSide(color: _border),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderSide: BorderSide(color: _amber),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Align(
                  alignment: Alignment.centerRight,
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      GamePressable(
                        onTap: _publishing ? null : _seedGitUpdates,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: _surfaceAlt,
                            border: Border.all(color: _cyan, width: 1.5),
                          ),
                          child: const Text(
                            'SEED GIT UPDATES',
                            style: TextStyle(
                              fontFamily: 'Silkscreen',
                              color: _cyan,
                              fontSize: 9.5,
                            ),
                          ),
                        ),
                      ),
                      GamePressable(
                        onTap: _publishing ? null : _publishUpdate,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF1A2A46),
                            border: Border.all(color: _amber, width: 1.5),
                          ),
                          child: Text(
                            _publishing ? 'PUBLISHING...' : 'UPLOAD TO FIREBASE',
                            style: const TextStyle(
                              fontFamily: 'Silkscreen',
                              color: _amber,
                              fontSize: 10,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            'PUBLISHED FIREBASE UPDATES',
            style: TextStyle(
              fontFamily: 'Silkscreen',
              color: _cyan,
              fontSize: 10,
            ),
          ),
          const SizedBox(height: 8),
          if (snap.updates.isEmpty)
            const Text(
              'No updates stored in Firestore yet.',
              style: TextStyle(color: _muted, fontSize: 12),
            )
          else
            for (final u in snap.updates)
              Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: _surface,
                  border: Border.all(color: _border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            border: Border.all(
                              color: u.kind == 'upcoming' ? _amber : _cyan,
                            ),
                          ),
                          child: Text(
                            '${u.version} ${u.kind.toUpperCase()}',
                            style: TextStyle(
                              fontFamily: 'Silkscreen',
                              color: u.kind == 'upcoming' ? _amber : _cyan,
                              fontSize: 8.5,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            u.title,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        _actionChip(
                          'DELETE',
                          _red,
                          () => _deleteUpdate(u),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      u.summary,
                      style: const TextStyle(
                        color: Color(0xFFCBD5E1),
                        fontSize: 11.5,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
        ],
      ),
    );
  }

  Widget _buildReportsTab(AdminDashboardSnapshot snap) {
    if (snap.reports.isEmpty) {
      return const Center(
        child: Text(
          'No player reports submitted yet.',
          style: TextStyle(color: _muted, fontSize: 12),
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(14),
      itemCount: snap.reports.length,
      itemBuilder: (context, index) {
        final r = snap.reports[index];
        final catLabel =
            SecurityReportService.categories[r.category] ?? r.category;
        final statusColor = r.status == 'resolved'
            ? _green
            : (r.status == 'reviewed' ? _cyan : _red);
        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: _surface,
            border: Border.all(color: _border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      catLabel.toUpperCase(),
                      style: const TextStyle(
                        fontFamily: 'Silkscreen',
                        color: _amber,
                        fontSize: 10,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      border: Border.all(color: statusColor),
                    ),
                    child: Text(
                      r.status.toUpperCase(),
                      style: TextStyle(
                        fontFamily: 'Silkscreen',
                        color: statusColor,
                        fontSize: 8.5,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                'Reporter UID: ${r.reporterUid}${r.reportedPlayer.isNotEmpty ? " | Reported: ${r.reportedPlayer}" : ""}',
                style: const TextStyle(color: _muted, fontSize: 11),
              ),
              const SizedBox(height: 6),
              Text(
                r.details,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                children: [
                  if (r.status != 'reviewed')
                    _actionChip(
                      'MARK REVIEWED',
                      _cyan,
                      () => _setReportStatus(r, 'reviewed'),
                    ),
                  if (r.status != 'resolved')
                    _actionChip(
                      'RESOLVE',
                      _green,
                      () => _setReportStatus(r, 'resolved'),
                    ),
                  if (r.status != 'open')
                    _actionChip(
                      'REOPEN',
                      _amber,
                      () => _setReportStatus(r, 'open'),
                    ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildLogsTab(AdminDashboardSnapshot snap) {
    final query = _logSearchCtrl.text.trim().toLowerCase();
    final filtered = snap.activityLogs.where((log) {
      if (query.isEmpty) return true;
      return log.uid.toLowerCase().contains(query) ||
          log.action.toLowerCase().contains(query) ||
          log.target.toLowerCase().contains(query) ||
          log.details.toLowerCase().contains(query);
    }).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
      children: [
        TextField(
          controller: _logSearchCtrl,
          onChanged: (_) => setState(() {}),
          style: const TextStyle(color: Colors.white, fontSize: 12),
          decoration: const InputDecoration(
            hintText: 'Filter logs by action, UID, target, or details',
            hintStyle: TextStyle(color: _muted, fontSize: 11.5),
            prefixIcon: Icon(Icons.search, color: _muted, size: 18),
            filled: true,
            fillColor: _surface,
            isDense: true,
            enabledBorder: OutlineInputBorder(
              borderSide: BorderSide(color: _border),
            ),
            focusedBorder: OutlineInputBorder(
              borderSide: BorderSide(color: _amber),
            ),
          ),
        ),
        const SizedBox(height: 8),
        if (filtered.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: Center(
              child: Text(
                'No user activity logs recorded yet.',
                style: TextStyle(color: _muted, fontSize: 12),
              ),
            ),
          )
        else
          for (final log in filtered)
            Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: _surface,
                border: Border.all(color: _border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          border: Border.all(color: _cyan),
                        ),
                        child: Text(
                          log.action.toUpperCase(),
                          style: const TextStyle(
                            fontFamily: 'Silkscreen',
                            color: _cyan,
                            fontSize: 8.5,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'UID: ${log.uid}${log.target.isNotEmpty ? " | ${log.target}" : ""}',
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: _muted, fontSize: 10.5),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Text(
                    log.details,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11.5,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
      ],
    );
  }

  Widget _actionChip(String label, Color color, VoidCallback onTap) {
    return GamePressable(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: _surfaceAlt,
          border: Border.all(color: color),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: 'Silkscreen',
            color: color,
            fontSize: 8.5,
          ),
        ),
      ),
    );
  }
}

class _BarDatum {
  const _BarDatum(this.label, this.value, this.color);

  final String label;
  final int value;
  final Color color;
}

class _SummaryBarChartPainter extends CustomPainter {
  const _SummaryBarChartPainter({required this.bars});

  final List<_BarDatum> bars;

  @override
  void paint(Canvas canvas, Size size) {
    if (bars.isEmpty) return;
    final gridPaint = Paint()
      ..color = const Color(0xFF1F2E49)
      ..strokeWidth = 1;
    for (int i = 0; i <= 4; i++) {
      final y = size.height * (i / 4);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final maxVal = math.max(
      1,
      bars.fold<int>(0, (prev, b) => math.max(prev, b.value)),
    );
    final slotW = size.width / bars.length;
    final barW = math.min(36.0, slotW * 0.48);

    for (int i = 0; i < bars.length; i++) {
      final b = bars[i];
      final ratio = (b.value / maxVal).clamp(0.0, 1.0);
      final barH = math.max(b.value > 0 ? 6.0 : 2.0, (size.height - 10) * ratio);
      final left = slotW * i + (slotW - barW) / 2;
      final top = size.height - barH;
      final rect = Rect.fromLTWH(left, top, barW, barH);
      canvas.drawRect(rect, Paint()..color = b.color.withValues(alpha: 0.85));
      canvas.drawRect(
        rect,
        Paint()
          ..color = b.color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _SummaryBarChartPainter oldDelegate) =>
      oldDelegate.bars != bars;
}

class _ModerateReasonDialog extends StatefulWidget {
  const _ModerateReasonDialog({
    required this.playerNickname,
    required this.action,
  });

  final String playerNickname;
  final String action;

  @override
  State<_ModerateReasonDialog> createState() => _ModerateReasonDialogState();
}

class _ModerateReasonDialogState extends State<_ModerateReasonDialog> {
  final TextEditingController _reasonCtrl = TextEditingController();
  int _days = 7;

  @override
  void dispose() {
    _reasonCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isBan = widget.action == 'ban';
    final mq = MediaQuery.of(context);
    final bool keyboardOpen = mq.viewInsets.bottom > 60;
    final double maxH =
        (mq.size.height - mq.viewInsets.bottom - (keyboardOpen ? 8.0 : 28.0))
            .clamp(56.0, 360.0);
    final accent = isBan ? const Color(0xFFEF4444) : const Color(0xFFF3A833);

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: EdgeInsets.symmetric(
        horizontal: 16,
        vertical: keyboardOpen ? 4 : 14,
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: 420, maxHeight: maxH),
        child: Container(
          decoration: BoxDecoration(
            color: const Color(0xFF10182B),
            border: Border.all(color: const Color(0xFF2B3B56), width: 1.5),
          ),
          child: SingleChildScrollView(
            padding: EdgeInsets.all(keyboardOpen ? 10 : 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  isBan
                      ? 'BAN ${widget.playerNickname}'
                      : 'SUSPEND ${widget.playerNickname}',
                  style: TextStyle(
                    fontFamily: 'Silkscreen',
                    color: accent,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(height: keyboardOpen ? 6 : 10),
                if (!isBan) ...[
                  const Text(
                    'Duration (days)',
                    style: TextStyle(color: Color(0xFF94A3B8), fontSize: 11),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [1, 3, 7, 14, 30].map((d) {
                      return ChoiceChip(
                        label: Text('${d}d'),
                        selected: _days == d,
                        onSelected: (_) => setState(() => _days = d),
                      );
                    }).toList(),
                  ),
                  SizedBox(height: keyboardOpen ? 6 : 10),
                ],
                TextField(
                  controller: _reasonCtrl,
                  maxLines: keyboardOpen ? 1 : 2,
                  style: const TextStyle(color: Colors.white, fontSize: 12),
                  decoration: const InputDecoration(
                    isDense: true,
                    labelText: 'Reason',
                    labelStyle: TextStyle(
                      color: Color(0xFF94A3B8),
                      fontSize: 11,
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderSide: BorderSide(color: Color(0xFF2B3B56)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderSide: BorderSide(color: Color(0xFFF3A833)),
                    ),
                  ),
                ),
                SizedBox(height: keyboardOpen ? 6 : 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text(
                        'CANCEL',
                        style: TextStyle(color: Color(0xFF94A3B8)),
                      ),
                    ),
                    TextButton(
                      onPressed: () => Navigator.of(context).pop((
                        reason: _reasonCtrl.text.trim(),
                        days: _days,
                      )),
                      child: Text(
                        isBan ? 'CONFIRM BAN' : 'CONFIRM SUSPEND',
                        style: TextStyle(color: accent),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
