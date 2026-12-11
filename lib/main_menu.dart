import 'package:flutter/material.dart';
import 'package:nettrace_development/campaign/campaign_modals.dart';
import 'package:nettrace_development/services/admin_service.dart';
import 'package:nettrace_development/services/game_audio_service.dart';
import 'package:nettrace_development/services/game_updates_service.dart';
import 'package:nettrace_development/state/app_providers.dart';
import 'package:nettrace_development/state/app_state.dart';
import 'package:nettrace_development/widget/animated_background.dart';
import 'package:nettrace_development/widget/cyber_button.dart';
import 'package:nettrace_development/widget/game_button.dart';
import 'package:nettrace_development/widget/nettrace_branding.dart';
import 'package:nettrace_development/widget/top_bar_modals.dart';
import 'package:nettrace_development/widget/game_transitions.dart';
import 'package:nettrace_development/widget/game_pressable.dart';

class MainMenu extends StatefulWidget {
  const MainMenu({super.key, this.hasSavedProgress});

  final bool? hasSavedProgress;

  @override
  State<MainMenu> createState() => _MainMenuState();
}

class _MainMenuState extends State<MainMenu> {
  static const List<String> _buttonAssets = [
    'assets/buttons_icon/header_buttons/notes.png',
    'assets/buttons_icon/header_buttons/profile.png',
    'assets/buttons_icon/header_buttons/settings.png',
    'assets/buttons_icon/continue_buttons/continue_default.png',
    'assets/buttons_icon/continue_buttons/continue_pressed.png',
    'assets/buttons_icon/load_game_buttons/loadGame_default.png',
    'assets/buttons_icon/load_game_buttons/loadGame_hovered.png',
    'assets/buttons_icon/load_game_buttons/loadGame_pressed.png',
    'assets/buttons_icon/start_game_buttons/startGame_default.png',
    'assets/buttons_icon/start_game_buttons/startGame_hovered.png',
    'assets/buttons_icon/start_game_buttons/startGame_pressed.png',
    'assets/buttons_icon/sandbox_buttons/sandbox_default.png',
    'assets/buttons_icon/sandbox_buttons/sandbox_hovered.png',
    'assets/buttons_icon/sandbox_buttons/sandbox_pressed.png',
    'assets/buttons_icon/instructor_mode_buttons/instructorMode_default.png',
    'assets/buttons_icon/instructor_mode_buttons/instructorMode_hovered.png',
    'assets/buttons_icon/instructor_mode_buttons/instructorMode_pressed.png',
  ];

  bool _isAdmin = false;

  @override
  void initState() {
    super.initState();
    GameAudioService.instance.setMusicScene(GameMusicScene.menu);
    AdminService.instance.isCurrentUserAdmin().then((admin) {
      if (mounted && admin != _isAdmin) {
        setState(() => _isAdmin = admin);
      }
    });
  }

  void _safePrecache(String assetPath) {
    precacheImage(
      AssetImage(assetPath),
      context,
      onError: (exception, stackTrace) {},
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    for (final asset in _buttonAssets) {
      _safePrecache(asset);
    }
  }

  bool _checkAccountAllowed() {
    final state = NetTraceAppState.instance;
    if (!state.isAccountRestricted) return true;
    final label = state.isAccountBanned ? 'banned' : 'suspended';
    final reason = state.statusReason.isNotEmpty
        ? ' Reason: ${state.statusReason}'
        : '';
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Your account is $label.$reason'),
        backgroundColor: const Color(0xFF7F1D1D),
      ),
    );
    return false;
  }

  Future<void> _openLoadGameModal() async {
    if (!_checkAccountAllowed()) return;
    final chosen = await showSaveSlotsModal(
      context: context,
      isSaveMode: false,
    );
    if (chosen != null && mounted) {
      Navigator.of(context).pushNamed('/campaign', arguments: chosen);
    }
  }

  @override
  Widget build(BuildContext context) {
    final Size screenSize = MediaQuery.of(context).size;
    final double screenWidth = screenSize.width;
    final state = context.watchAppState();
    final unreadCount = context.watchActivityLog().unreadNotificationCount;

    final double leftPadding = (screenWidth * (52.0 / 991.0)).clamp(20.0, 68.0);
    final double buttonIndent = (screenWidth * (14.0 / 991.0)).clamp(6.0, 14.0);
    final double rightPadding = (screenWidth * (28.0 / 991.0)).clamp(
      14.0,
      32.0,
    );
    final double menuButtonWidth = (screenWidth * (250.0 / 991.0)).clamp(
      210.0,
      255.0,
    );
    final double menuButtonHeight = menuButtonWidth * (52.0 / 300.0);
    final double logoIconSize = (screenWidth * (54.0 / 991.0)).clamp(
      42.0,
      54.0,
    );
    final double wordmarkHeight = (screenWidth * (28.0 / 991.0)).clamp(
      22.0,
      28.0,
    );

    return Scaffold(
      backgroundColor: Colors.black,
      resizeToAvoidBottomInset: false,
      body: NetTraceBackground(
        showScrim: false,
        child: SafeArea(
          child: Padding(
            padding: EdgeInsets.only(
              left: leftPadding,
              right: rightPadding,
              top: 14,
              bottom: 10,
            ),
            child: ListenableBuilder(
              listenable: state,
              builder: (context, _) {
                final bool hasSave =
                    widget.hasSavedProgress ?? state.hasSavedCampaign;

                return Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // ── Left Rail: Top-Left Logo + 5 Stacked Menu Buttons ──
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          GameEntrance(
                            from: const Offset(-20, 0),
                            child: NetTraceBranding.horizontal(
                              iconSize: logoIconSize,
                              wordmarkHeight: wordmarkHeight,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Expanded(
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: Padding(
                                padding: EdgeInsets.only(left: buttonIndent),
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerLeft,
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      GameEntrance(
                                        from: const Offset(-23, 0),
                                        order: 1,
                                        child: GameButton(
                                          defaultAsset: hasSave
                                              ? 'assets/buttons_icon/start_game_buttons/startGame_default.png'
                                              : 'assets/buttons_icon/start_game_buttons/startGame_hovered.png',
                                          hoveredAsset: 'assets/buttons_icon/start_game_buttons/startGame_hovered.png',
                                          pressedAsset: 'assets/buttons_icon/start_game_buttons/startGame_pressed.png',
                                          width: menuButtonWidth,
                                          height: menuButtonHeight,
                                          scaleOnHover: 1.02,
                                          scaleOnPress: 0.97,
                                          semanticLabel: 'Start Game',
                                          onTap: () =>
                                              Navigator.of(context)
                                                  .pushNamed('/campaign'),
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      GameEntrance(
                                        from: const Offset(-23, 0),
                                        order: 2,
                                        child: GameButton(
                                          defaultAsset: 'assets/buttons_icon/continue_buttons/continue_default.png',
                                          hoveredAsset: 'assets/buttons_icon/continue_buttons/continue_default.png',
                                          pressedAsset: 'assets/buttons_icon/continue_buttons/continue_pressed.png',
                                          width: menuButtonWidth,
                                          height: menuButtonHeight,
                                          scaleOnHover: 1.02,
                                          scaleOnPress: 0.97,
                                          semanticLabel: 'Continue Game',
                                          onTap: hasSave
                                              ? () => Navigator.of(context)
                                                    .pushNamed(
                                                      '/campaign',
                                                      arguments:
                                                          state.latestSaveSlot,
                                                    )
                                              : null,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      GameEntrance(
                                        from: const Offset(-23, 0),
                                        order: 3,
                                        child: GameButton(
                                          defaultAsset: 'assets/buttons_icon/load_game_buttons/loadGame_default.png',
                                          hoveredAsset: 'assets/buttons_icon/load_game_buttons/loadGame_hovered.png',
                                          pressedAsset: 'assets/buttons_icon/load_game_buttons/loadGame_pressed.png',
                                          width: menuButtonWidth,
                                          height: menuButtonHeight,
                                          scaleOnHover: 1.02,
                                          scaleOnPress: 0.97,
                                          semanticLabel: 'Load Game',
                                          onTap: hasSave
                                              ? _openLoadGameModal
                                              : null,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      GameEntrance(
                                        from: const Offset(-23, 0),
                                        order: 4,
                                        child: GameButton(
                                          defaultAsset: 'assets/buttons_icon/sandbox_buttons/sandbox_default.png',
                                          hoveredAsset: 'assets/buttons_icon/sandbox_buttons/sandbox_hovered.png',
                                          pressedAsset: 'assets/buttons_icon/sandbox_buttons/sandbox_pressed.png',
                                          width: menuButtonWidth,
                                          height: menuButtonHeight,
                                          scaleOnHover: 1.02,
                                          scaleOnPress: 0.97,
                                          semanticLabel: 'Sandbox Mode',
                                          onTap: () =>
                                              Navigator.of(context)
                                                  .pushNamed('/sandbox'),
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      GameEntrance(
                                        from: const Offset(-23, 0),
                                        order: 5,
                                        child: Stack(
                                          clipBehavior: Clip.none,
                                          children: [
                                            Opacity(
                                              opacity:
                                                  state.canAccessInstructorMode
                                                  ? 1.0
                                                  : 0.65,
                                              child: GameButton(
                                                defaultAsset:
                                                    'assets/buttons_icon/instructor_mode_buttons/instructorMode_default.png',
                                                hoveredAsset:
                                                    'assets/buttons_icon/instructor_mode_buttons/instructorMode_hovered.png',
                                                pressedAsset:
                                                    'assets/buttons_icon/instructor_mode_buttons/instructorMode_pressed.png',
                                                width: menuButtonWidth,
                                                height: menuButtonHeight,
                                                scaleOnHover:
                                                    state.canAccessInstructorMode
                                                    ? 1.02
                                                    : 1.0,
                                                scaleOnPress: 0.97,
                                                semanticLabel:
                                                    'Instructor Mode',
                                                onTap: () {
                                                  if (state
                                                      .canAccessInstructorMode) {
                                                    Navigator.of(context)
                                                        .pushNamed(
                                                          '/instructor',
                                                        );
                                                    return;
                                                  }
                                                  ScaffoldMessenger.of(context)
                                                    ..hideCurrentSnackBar()
                                                    ..showSnackBar(
                                                      const SnackBar(
                                                        content: Text(
                                                          'Your account is not in the Instructor role.',
                                                        ),
                                                      ),
                                                    );
                                                },
                                              ),
                                            ),
                                            if (!state.canAccessInstructorMode)
                                              Positioned(
                                                right: 6,
                                                top: -4,
                                                child: IgnorePointer(
                                                  child: Container(
                                                    padding:
                                                        const EdgeInsets.symmetric(
                                                          horizontal: 5,
                                                          vertical: 2,
                                                        ),
                                                    decoration: BoxDecoration(
                                                      color: const Color(
                                                        0xEE0F172A,
                                                      ),
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                            4,
                                                          ),
                                                      border: Border.all(
                                                        color: const Color(
                                                          0xFFF59E0B,
                                                        ),
                                                        width: 1.2,
                                                      ),
                                                    ),
                                                    child: const Row(
                                                      mainAxisSize:
                                                          MainAxisSize.min,
                                                      children: [
                                                        Icon(
                                                          Icons.lock,
                                                          size: 10,
                                                          color: Color(
                                                            0xFFF59E0B,
                                                          ),
                                                        ),
                                                        SizedBox(width: 3),
                                                        Text(
                                                          'LOCKED',
                                                          style: TextStyle(
                                                            fontFamily:
                                                                'Silkscreen',
                                                            color: Color(
                                                              0xFFF59E0B,
                                                            ),
                                                            fontSize: 7.5,
                                                            fontWeight:
                                                                FontWeight.w700,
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
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // ── Right Edge Rail: Nickname Chip + Vertical Icon Column ──
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        ConstrainedBox(
                          constraints: BoxConstraints(
                            maxWidth: screenWidth * 0.45,
                          ),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerRight,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                            GamePressable(
                              onTap: () => showProfileModal(context),
                              child: CustomPaint(
                                painter: const PixelChamferPainter(
                                  fillColor: Color(0xDD141C2E),
                                  borderColor: Color(0xFF546082),
                                  notchSize: 3,
                                  borderWidth: 2,
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 14,
                                  ),
                                  child: ConstrainedBox(
                                    constraints: BoxConstraints(maxWidth: screenWidth * 0.2),
                                    child: Text(
                                    state.nickname.toUpperCase(),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontFamily: 'Silkscreen',
                                      color: Color(0xFFF3A833),
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                    ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            if (_isAdmin) ...[
                              Semantics(
                                button: true,
                                label: 'Admin Dashboard',
                                child: GamePressable(
                                  key: const Key('main_menu_admin_btn'),
                                  onTap: () =>
                                      Navigator.of(context).pushNamed('/admin'),
                                  child: CustomPaint(
                                    painter: const PixelChamferPainter(
                                      fillColor: Color(0xDD1A2540),
                                      borderColor: Color(0xFFF3A833),
                                      notchSize: 3,
                                      borderWidth: 2,
                                    ),
                                    child: const Padding(
                                      padding: EdgeInsets.all(13),
                                      child: Icon(
                                        Icons.admin_panel_settings_outlined,
                                        color: Color(0xFFF3A833),
                                        size: 22,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                            ],
                            Semantics(
                              button: true,
                              label: 'Leaderboard',
                              child: GamePressable(
                                key: const Key('main_menu_leaderboard_btn'),
                                onTap: () => showLeaderboardModal(context),
                                child: CustomPaint(
                                  painter: const PixelChamferPainter(
                                    fillColor: Color(0xDD141C2E),
                                    borderColor: Color(0xFF546082),
                                    notchSize: 3,
                                    borderWidth: 2,
                                  ),
                                  child: const Padding(
                                    padding: EdgeInsets.all(13),
                                    child: Icon(
                                      Icons.emoji_events_outlined,
                                      color: Color(0xFFF3A833),
                                      size: 22,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Semantics(
                              button: true,
                              label: 'Report Issue',
                              child: GamePressable(
                                key: const Key('main_menu_report_btn'),
                                onTap: () => showPlayerReportModal(context),
                                child: CustomPaint(
                                  painter: const PixelChamferPainter(
                                    fillColor: Color(0xDD141C2E),
                                    borderColor: Color(0xFF546082),
                                    notchSize: 3,
                                    borderWidth: 2,
                                  ),
                                  child: const Padding(
                                    padding: EdgeInsets.all(13),
                                    child: Icon(
                                      Icons.flag_outlined,
                                      color: Colors.white,
                                      size: 22,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Semantics(
                              button: true,
                              label: 'Notifications',
                              child: GamePressable(
                                onTap: () => showNotificationsModal(context),
                                child: CustomPaint(
                                  painter: const PixelChamferPainter(
                                    fillColor: Color(0xDD141C2E),
                                    borderColor: Color(0xFF546082),
                                    notchSize: 3,
                                    borderWidth: 2,
                                  ),
                                    child: Padding(
                                      padding: const EdgeInsets.all(13),
                                      child: Stack(
                                        clipBehavior: Clip.none,
                                        children: [
                                          const Icon(
                                            Icons.notifications_outlined,
                                            color: Colors.white,
                                            size: 22,
                                          ),
                                          if (unreadCount > 0)
                                            Positioned(
                                              right: -3,
                                              top: -3,
                                              child: Container(
                                                width: 9,
                                                height: 9,
                                                decoration: const BoxDecoration(
                                                  color: Color(0xFFF3A833),
                                                  shape: BoxShape.circle,
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                        const SizedBox(height: 8),

                        Expanded(
                          child: Align(
                            alignment: Alignment.centerRight,
                            child: GameEntrance(
                              from: const Offset(20, 0),
                              order: 3,
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerRight,
                                child: CustomPaint(
                                  painter: PixelChamferPainter(
                                    fillColor: const Color(0xFF141C2E)
                                        .withValues(alpha: 0.88),
                                    borderColor: const Color(0xFF546082),
                                    notchSize: 4,
                                    borderWidth: 2,
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 10,
                                    ),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        _RightRailIconSlot(
                                          asset: 'assets/buttons_icon/header_buttons/notes.png',
                                          label: 'Notes',
                                          onTap: () => showNoteModal(context),
                                        ),
                                        const _RailDivider(),
                                        _RightRailIconSlot(
                                          asset: 'assets/buttons_icon/header_buttons/profile.png',
                                          label: 'Profile',
                                          onTap: () =>
                                              showProfileModal(context),
                                        ),
                                        const _RailDivider(),
                                        _RightRailIconSlot(
                                          asset: 'assets/buttons_icon/header_buttons/settings.png',
                                          label: 'Settings',
                                          onTap: () =>
                                              showSettingsModal(context),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(height: 4),
                        Align(
                          alignment: Alignment.centerRight,
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              maxWidth: screenWidth * 0.35,
                            ),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerRight,
                              child: Text(
                                'Version ${AppReleaseInfo.currentVersion}',
                                style: TextStyle(
                                  fontFamily: 'Silkscreen',
                                  color: Colors.white.withValues(alpha: 0.55),
                                  fontSize: 9,
                                ),
                              ),
                            ),
                          ),
                        ),

                      ],
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _RightRailIconSlot extends StatelessWidget {
  const _RightRailIconSlot({
    required this.asset,
    required this.label,
    required this.onTap,
  });

  final String asset;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GameButton(
      defaultAsset: asset,
      width: 52,
      height: 40,
      scaleOnHover: 1.08,
      scaleOnPress: 0.94,
      semanticLabel: label,
      onTap: onTap,
    );
  }
}

class _RailDivider extends StatelessWidget {
  const _RailDivider();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Container(
        width: 36,
        height: 1.5,
        decoration: BoxDecoration(
          color: const Color(0xFF334155),
          borderRadius: BorderRadius.circular(1),
        ),
      ),
    );
  }
}
