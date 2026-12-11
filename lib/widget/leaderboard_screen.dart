import 'package:flutter/material.dart';
import 'package:nettrace_development/services/leaderboard_service.dart';
import 'package:nettrace_development/services/player_database_service.dart';
import 'package:nettrace_development/state/app_state.dart';
import 'package:nettrace_development/widget/game_pressable.dart';
import 'package:nettrace_development/widget/game_transitions.dart';
import 'package:nettrace_development/widget/nettrace_theme.dart';

enum _LeaderboardTab { global, chapters, badgesLabs }

enum _LeaderboardRoleFilter { all, student, instructor }

class LeaderboardScreen extends StatefulWidget {
  const LeaderboardScreen({super.key});

  @override
  State<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends State<LeaderboardScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  late Future<List<LeaderboardEntry>> _entries = LeaderboardService.instance
      .fetchTop(limit: 50);
  _LeaderboardTab _tab = _LeaderboardTab.global;
  _LeaderboardRoleFilter _roleFilter = _LeaderboardRoleFilter.all;
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _reload() {
    setState(() {
      _entries = LeaderboardService.instance.fetchTop(limit: 50);
    });
  }

  List<LeaderboardEntry> _sortedAndFiltered(List<LeaderboardEntry> raw) {
    final ordered = raw.where((e) {
      if (e.isAdmin) return false;
      switch (_roleFilter) {
        case _LeaderboardRoleFilter.all:
          return true;
        case _LeaderboardRoleFilter.student:
          return e.accountRole == NetTraceAppState.roleStudent;
        case _LeaderboardRoleFilter.instructor:
          return e.accountRole == NetTraceAppState.roleInstructor;
      }
    }).toList()
      ..sort((a, b) {
        switch (_tab) {
          case _LeaderboardTab.global:
            final s = b.score.compareTo(a.score);
            return s != 0 ? s : b.updatedAtMs.compareTo(a.updatedAtMs);
          case _LeaderboardTab.chapters:
            final c = b.highestChapter.compareTo(a.highestChapter);
            if (c != 0) return c;
            return b.score.compareTo(a.score);
          case _LeaderboardTab.badgesLabs:
            final bl = (b.badgeCount + b.fieldLabsCompleted).compareTo(
              a.badgeCount + a.fieldLabsCompleted,
            );
            if (bl != 0) return bl;
            return b.score.compareTo(a.score);
        }
      });

    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return ordered;
    return ordered
        .where((e) => e.nickname.toLowerCase().contains(q))
        .toList(growable: false);
  }

  static ({String label, Color color, IconData icon}) _tierFor(
    LeaderboardEntry entry,
  ) {
    if (entry.highestChapter >= 9) {
      return (
        label: 'NET ARCHITECT',
        color: NetTraceColors.gold,
        icon: Icons.workspace_premium_outlined,
      );
    }
    if (entry.highestChapter >= 6) {
      return (
        label: 'CCNA TECH',
        color: NetTraceColors.cyan,
        icon: Icons.shield_outlined,
      );
    }
    if (entry.highestChapter >= 3) {
      return (
        label: 'JR ADMIN',
        color: NetTraceColors.success,
        icon: Icons.military_tech_outlined,
      );
    }
    return (
      label: 'TRAINEE',
      color: NetTraceColors.muted,
      icon: Icons.lan_outlined,
    );
  }

  @override
  Widget build(BuildContext context) {
    final activeUid = PlayerDatabaseService.instance.activeUid;
    final compact = MediaQuery.of(context).size.width < 560;

    return Scaffold(
      backgroundColor: NetTraceColors.backdrop,
      resizeToAvoidBottomInset: false,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [NetTraceColors.backdropTop, NetTraceColors.backdrop],
          ),
        ),
        child: SafeArea(
          maintainBottomViewPadding: true,
          child: GameEntrance(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildHeader(compact),
                  const SizedBox(height: 10),
                  _buildTabStrip(),
                  _buildColumnHeaders(compact),
                  Expanded(
                    child: Container(
                      decoration: const BoxDecoration(
                        color: NetTraceColors.panelDeep,
                        border: Border(
                          left: BorderSide(color: NetTraceColors.rule, width: 1),
                          right: BorderSide(color: NetTraceColors.rule, width: 1),
                          bottom: BorderSide(color: NetTraceColors.rule, width: 1),
                        ),
                      ),
                      child: FutureBuilder<List<LeaderboardEntry>>(
                        future: _entries,
                        builder: (context, snapshot) {
                          if (snapshot.connectionState != ConnectionState.done) {
                            return const Center(
                              child: CircularProgressIndicator(
                                color: NetTraceColors.cyan,
                              ),
                            );
                          }
                          if (snapshot.hasError) {
                            return Center(
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: Text(
                                  'Could not load leaderboard: ${snapshot.error}',
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    color: NetTraceColors.danger,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            );
                          }

                          final allItems = snapshot.data ?? const [];
                          final items = _sortedAndFiltered(allItems);
                          if (items.isEmpty) {
                            return Center(
                              child: Padding(
                                padding: const EdgeInsets.all(20),
                                child: Text(
                                  allItems.isEmpty
                                      ? 'No ranked players synced yet. Sign in and save progress to appear here.'
                                      : _query.trim().isNotEmpty
                                      ? 'No players match "${_query.trim()}".'
                                      : 'No players found for this role filter.',
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    color: NetTraceColors.muted,
                                    fontSize: 12.5,
                                  ),
                                ),
                              ),
                            );
                          }

                          final myRank = activeUid == null
                              ? -1
                              : items.indexWhere((e) => e.uid == activeUid);

                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Expanded(
                                child: ListView.separated(
                                  itemCount: items.length,
                                  separatorBuilder: (_, _) => const Divider(
                                    height: 1,
                                    thickness: 1,
                                    color: NetTraceColors.divider,
                                  ),
                                  itemBuilder: (context, index) {
                                    final entry = items[index];
                                    return _LeaderboardRow(
                                      rank: index + 1,
                                      entry: entry,
                                      tier: _tierFor(entry),
                                      isMe:
                                          activeUid != null &&
                                          entry.uid == activeUid,
                                      compact: compact,
                                    );
                                  },
                                ),
                              ),
                              if (myRank >= 0)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 8,
                                  ),
                                  decoration: const BoxDecoration(
                                    color: NetTraceColors.navyRaised,
                                    border: Border(
                                      top: BorderSide(
                                        color: NetTraceColors.slateSoft,
                                        width: 1.5,
                                      ),
                                    ),
                                  ),
                                  child: Text(
                                    'YOUR STANDING: #${myRank + 1} OF ${items.length} PLAYERS',
                                    textAlign: TextAlign.center,
                                    style: NetTraceText.label(
                                      size: 9,
                                      color: NetTraceColors.cyanSoft,
                                      letterSpacing: 0.5,
                                    ),
                                  ),
                                ),
                            ],
                          );
                        },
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

  Widget _buildHeader(bool compact) {
    final backBtn = Navigator.canPop(context)
        ? GamePressable(
            onTap: () => Navigator.of(context).maybePop(),
            child: Container(
              width: 34,
              height: 34,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: NetTraceColors.panel,
                borderRadius: const BorderRadius.all(Radius.circular(8)),
                border: Border.all(color: NetTraceColors.slateSoft, width: 1.5),
              ),
              child: const Icon(
                Icons.chevron_left,
                color: Colors.white,
                size: 20,
              ),
            ),
          )
        : const SizedBox.shrink();

    final searchBox = SizedBox(
      width: compact ? double.infinity : 230,
      height: 34,
      child: TextField(
        controller: _searchCtrl,
        onChanged: (v) => setState(() => _query = v),
        style: const TextStyle(color: Colors.white, fontSize: 12),
        decoration: InputDecoration(
          isDense: true,
          filled: true,
          fillColor: NetTraceColors.navy,
          hintText: 'Search player...',
          hintStyle: const TextStyle(color: NetTraceColors.muted, fontSize: 11.5),
          prefixIcon: const Icon(
            Icons.search,
            size: 16,
            color: NetTraceColors.muted,
          ),
          suffixIcon: _query.isNotEmpty
              ? IconButton(
                  padding: EdgeInsets.zero,
                  iconSize: 15,
                  color: NetTraceColors.muted,
                  onPressed: () {
                    _searchCtrl.clear();
                    setState(() => _query = '');
                  },
                  icon: const Icon(Icons.close),
                )
              : null,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 10,
            vertical: 8,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: const BorderRadius.all(Radius.circular(7)),
            borderSide: const BorderSide(color: NetTraceColors.rule, width: 1.3),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: const BorderRadius.all(Radius.circular(7)),
            borderSide: const BorderSide(color: NetTraceColors.cyan, width: 1.4),
          ),
        ),
      ),
    );

    final refreshBtn = GamePressable(
      onTap: _reload,
      child: Container(
        height: 34,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: NetTraceColors.navyRaised,
          borderRadius: const BorderRadius.all(Radius.circular(7)),
          border: Border.all(color: NetTraceColors.cyan, width: 1.3),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.refresh, size: 14, color: NetTraceColors.cyan),
            if (!compact) ...[
              const SizedBox(width: 5),
              Text(
                'REFRESH',
                style: NetTraceText.label(size: 8.5, color: NetTraceColors.cyan),
              ),
            ],
          ],
        ),
      ),
    );

    if (compact) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              backBtn,
              if (Navigator.canPop(context)) const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'CAMPUS LEADERBOARD',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: NetTraceText.heading(
                    size: 14,
                    color: NetTraceColors.gold,
                  ),
                ),
              ),
              refreshBtn,
            ],
          ),
          const SizedBox(height: 8),
          searchBox,
        ],
      );
    }

    return Row(
      children: [
        backBtn,
        if (Navigator.canPop(context)) const SizedBox(width: 10),
        Expanded(
          child: Text(
            'CAMPUS LEADERBOARD',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: NetTraceText.heading(size: 15, color: NetTraceColors.gold),
          ),
        ),
        const SizedBox(width: 10),
        searchBox,
        const SizedBox(width: 8),
        refreshBtn,
      ],
    );
  }

  Widget _buildTabStrip() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _LeaderboardScopeTab(
                label: 'GLOBAL',
                selected: _tab == _LeaderboardTab.global,
                onTap: () => setState(() => _tab = _LeaderboardTab.global),
              ),
              _LeaderboardScopeTab(
                label: 'CHAPTERS',
                selected: _tab == _LeaderboardTab.chapters,
                onTap: () => setState(() => _tab = _LeaderboardTab.chapters),
              ),
              _LeaderboardScopeTab(
                label: 'BADGES & LABS',
                selected: _tab == _LeaderboardTab.badgesLabs,
                onTap: () => setState(() => _tab = _LeaderboardTab.badgesLabs),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              Text(
                'ROLE:',
                style: NetTraceText.label(size: 8.5, color: NetTraceColors.muted),
              ),
              const SizedBox(width: 8),
              _LeaderboardRoleChip(
                key: const Key('leaderboard_role_all'),
                label: 'ALL',
                selected: _roleFilter == _LeaderboardRoleFilter.all,
                accent: NetTraceColors.cyan,
                onTap: () =>
                    setState(() => _roleFilter = _LeaderboardRoleFilter.all),
              ),
              const SizedBox(width: 6),
              _LeaderboardRoleChip(
                key: const Key('leaderboard_role_student'),
                label: 'STUDENTS',
                selected: _roleFilter == _LeaderboardRoleFilter.student,
                accent: NetTraceColors.gold,
                onTap: () =>
                    setState(() => _roleFilter = _LeaderboardRoleFilter.student),
              ),
              const SizedBox(width: 6),
              _LeaderboardRoleChip(
                key: const Key('leaderboard_role_instructor'),
                label: 'INSTRUCTORS',
                selected: _roleFilter == _LeaderboardRoleFilter.instructor,
                accent: NetTraceColors.cyan,
                onTap: () => setState(
                  () => _roleFilter = _LeaderboardRoleFilter.instructor,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
      ],
    );
  }

  Widget _buildColumnHeaders(bool compact) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 10 : 16,
        vertical: 8,
      ),
      decoration: const BoxDecoration(
        color: NetTraceColors.panel,
        border: Border(
          top: BorderSide(color: NetTraceColors.slateSoft, width: 1.5),
          left: BorderSide(color: NetTraceColors.rule, width: 1),
          right: BorderSide(color: NetTraceColors.rule, width: 1),
          bottom: BorderSide(color: NetTraceColors.rule, width: 1),
        ),
      ),
      child: Row(
        children: [
          SizedBox(
            width: compact ? 46 : 72,
            child: Text(
              'Ranking',
              style: NetTraceText.label(size: 9, color: NetTraceColors.muted),
            ),
          ),
          Expanded(
            flex: 4,
            child: Text(
              'Player',
              style: NetTraceText.label(size: 9, color: NetTraceColors.muted),
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              'Rank',
              style: NetTraceText.label(size: 9, color: NetTraceColors.muted),
            ),
          ),
          SizedBox(
            width: compact ? 74 : 104,
            child: Text(
              'Score',
              textAlign: TextAlign.right,
              style: NetTraceText.label(size: 9, color: NetTraceColors.muted),
            ),
          ),
        ],
      ),
    );
  }
}

class _LeaderboardScopeTab extends StatelessWidget {
  const _LeaderboardScopeTab({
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
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          gradient: selected
              ? const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0x001B2744), NetTraceColors.navyRaised],
                )
              : null,
          border: Border(
            bottom: BorderSide(
              color: selected ? NetTraceColors.cyan : Colors.transparent,
              width: 2,
            ),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: NetTraceText.label(
                size: 9.5,
                color: selected ? Colors.white : NetTraceColors.muted,
              ),
            ),
            if (selected) ...[
              const SizedBox(height: 3),
              Container(
                width: 4,
                height: 4,
                decoration: const BoxDecoration(
                  color: NetTraceColors.cyan,
                  shape: BoxShape.circle,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _LeaderboardRoleChip extends StatelessWidget {
  const _LeaderboardRoleChip({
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
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
        decoration: BoxDecoration(
          color: selected
              ? accent.withValues(alpha: 0.16)
              : NetTraceColors.navy,
          borderRadius: const BorderRadius.all(Radius.circular(5)),
          border: Border.all(
            color: selected ? accent : NetTraceColors.rule,
            width: 1.2,
          ),
        ),
        child: Text(
          label,
          style: NetTraceText.label(
            size: 8,
            color: selected ? accent : NetTraceColors.muted,
          ),
        ),
      ),
    );
  }
}

class _LeaderboardRow extends StatelessWidget {
  const _LeaderboardRow({
    required this.rank,
    required this.entry,
    required this.tier,
    required this.isMe,
    required this.compact,
  });

  final int rank;
  final LeaderboardEntry entry;
  final ({String label, Color color, IconData icon}) tier;
  final bool isMe;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final bool isTop1 = rank == 1;
    final bool isTop2 = rank == 2;
    final bool isTop3 = rank == 3;
    final bool isPodium = rank <= 3;

    final Color rankColor = switch (rank) {
      1 => NetTraceColors.gold,
      2 => NetTraceColors.cyan,
      3 => NetTraceColors.success,
      _ => NetTraceColors.muted,
    };

    final Gradient? rowGradient = switch (rank) {
      1 => const LinearGradient(
        colors: [Color(0x66B45309), Color(0x33F3A833), NetTraceColors.navy],
        stops: [0.0, 0.34, 0.72],
      ),
      2 => const LinearGradient(
        colors: [Color(0x4438BDF8), Color(0x221B2744), NetTraceColors.navy],
        stops: [0.0, 0.34, 0.72],
      ),
      3 => const LinearGradient(
        colors: [Color(0x4422C55E), Color(0x221B2744), NetTraceColors.navy],
        stops: [0.0, 0.34, 0.72],
      ),
      _ => null,
    };

    final Color flatBg =
        rank.isEven ? NetTraceColors.panelDeep : NetTraceColors.navy;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 10 : 16,
        vertical: isPodium ? 11 : 10,
      ),
      decoration: BoxDecoration(
        color: rowGradient == null ? flatBg : null,
        gradient: rowGradient,
        border: Border(
          left: BorderSide(
            color: isPodium
                ? rankColor
                : isMe
                ? NetTraceColors.cyan
                : Colors.transparent,
            width: isPodium || isMe ? 3 : 0,
          ),
        ),
      ),
      child: Row(
        children: [
          SizedBox(
            width: compact ? 46 : 72,
            child: Text(
              '$rank',
              style: NetTraceText.label(
                size: isTop1
                    ? 14
                    : isTop2 || isTop3
                    ? 13
                    : 11.5,
                color: rankColor,
              ),
            ),
          ),
          Expanded(
            flex: 4,
            child: Row(
              children: [
                Flexible(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(
                            child: Text(
                              entry.nickname,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: isPodium ? 13 : 12,
                                fontWeight: isPodium
                                    ? FontWeight.w700
                                    : FontWeight.w600,
                              ),
                            ),
                          ),
                          if (isMe) ...[
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 5,
                                vertical: 1,
                              ),
                              decoration: BoxDecoration(
                                color: NetTraceColors.panel,
                                borderRadius: const BorderRadius.all(
                                  Radius.circular(4),
                                ),
                                border: Border.all(color: NetTraceColors.cyan),
                              ),
                              child: Text(
                                'YOU',
                                style: NetTraceText.label(
                                  size: 7.5,
                                  color: NetTraceColors.cyan,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        entry.accountRole == NetTraceAppState.roleInstructor
                            ? 'INSTRUCTOR'
                            : 'STUDENT',
                        style: NetTraceText.label(
                          size: 7.5,
                          color:
                              entry.accountRole ==
                                  NetTraceAppState.roleInstructor
                              ? NetTraceColors.cyan
                              : NetTraceColors.gold,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            flex: 3,
            child: Row(
              children: [
                Icon(tier.icon, size: compact ? 15 : 17, color: tier.color),
                const SizedBox(width: 6),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tier.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'Silkscreen',
                          color: tier.color,
                          fontSize: compact ? 8 : 9,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        'Ch ${entry.highestChapter}/12 · ${entry.badgeCount}B · ${entry.fieldLabsCompleted}L',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: NetTraceColors.body,
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          SizedBox(
            width: compact ? 74 : 104,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Icon(
                  Icons.star_rounded,
                  size: compact ? 14 : 16,
                  color: isPodium ? rankColor : NetTraceColors.cyan,
                ),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    '${entry.score} PTS',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.right,
                    style: NetTraceText.label(
                      size: compact ? 8.5 : 10,
                      color: isPodium ? rankColor : Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
