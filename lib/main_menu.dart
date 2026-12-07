import 'package:flutter/material.dart';
import 'package:nettrace_development/campaign/campaign_modals.dart';
import 'package:nettrace_development/campaign/hud_pixel_widgets.dart';
import 'package:nettrace_development/services/game_audio_service.dart';
import 'package:nettrace_development/state/app_state.dart';
import 'package:nettrace_development/theme/nettrace_theme.dart';
import 'package:nettrace_development/widget/animated_background.dart';
import 'package:nettrace_development/widget/game_pressable.dart';
import 'package:nettrace_development/widget/game_transitions.dart';
import 'package:nettrace_development/widget/nettrace_branding.dart';
import 'package:nettrace_development/widget/pixel_frame.dart';
import 'package:nettrace_development/widget/pixel_menu_button.dart';
import 'package:nettrace_development/widget/top_bar_modals.dart';

class MainMenu extends StatefulWidget {
  const MainMenu({super.key, this.hasSavedProgress});

  final bool? hasSavedProgress;

  @override
  State<MainMenu> createState() => _MainMenuState();
}

class _MainMenuState extends State<MainMenu> {
  @override
  void initState() {
    super.initState();
    GameAudioService.instance.setMusicScene(GameMusicScene.menu);
  }

  Future<void> _openLoadGameModal() async {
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
    final state = NetTraceAppState.instance;

    final double leftPadding = (screenWidth * (52.0 / 991.0)).clamp(20.0, 68.0);
    final double buttonIndent = (screenWidth * (14.0 / 991.0)).clamp(6.0, 14.0);
    final double rightPadding = (screenWidth * (28.0 / 991.0)).clamp(14.0, 32.0);
    final double menuButtonWidth =
        (screenWidth * (250.0 / 991.0)).clamp(210.0, 270.0);
    final double menuButtonHeight = screenSize.height < 380 ? 40.0 : 46.0;
    final double logoIconSize = (screenWidth * (54.0 / 991.0)).clamp(42.0, 54.0);
    final double wordmarkHeight =
        (screenWidth * (28.0 / 991.0)).clamp(22.0, 28.0);

    return Scaffold(
      backgroundColor: Colors.black,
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
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          GameEntrance(
                            from: const Offset(-20, 0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                NetTraceBranding.horizontal(
                                  iconSize: logoIconSize,
                                  wordmarkHeight: wordmarkHeight,
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'CCNA FIELD TRAINING',
                                  style: NetTraceText.pixel(
                                    size: 8,
                                    color: NetTraceColors.textMuted,
                                    letterSpacing: 1.2,
                                    weight: FontWeight.w400,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 10),
                          Expanded(
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: Padding(
                                padding: EdgeInsets.only(left: buttonIndent),
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerLeft,
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      _entrance(
                                        1,
                                        PixelMenuButton(
                                          label: 'START GAME',
                                          icon: PixelIconKind.play,
                                          primary: !hasSave,
                                          width: menuButtonWidth,
                                          height: menuButtonHeight,
                                          onTap: () => Navigator.of(context)
                                              .pushNamed('/campaign'),
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      _entrance(
                                        2,
                                        PixelMenuButton(
                                          label: 'CONTINUE',
                                          icon: PixelIconKind.resume,
                                          primary: hasSave,
                                          width: menuButtonWidth,
                                          height: menuButtonHeight,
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
                                      _entrance(
                                        3,
                                        PixelMenuButton(
                                          label: 'LOAD GAME',
                                          icon: PixelIconKind.folder,
                                          width: menuButtonWidth,
                                          height: menuButtonHeight,
                                          onTap: hasSave ? _openLoadGameModal : null,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      _entrance(
                                        4,
                                        PixelMenuButton(
                                          label: 'SANDBOX',
                                          icon: PixelIconKind.flask,
                                          width: menuButtonWidth,
                                          height: menuButtonHeight,
                                          onTap: () => Navigator.of(context)
                                              .pushNamed('/sandbox'),
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      _entrance(
                                        5,
                                        PixelMenuButton(
                                          label: 'INSTRUCTOR',
                                          icon: PixelIconKind.board,
                                          width: menuButtonWidth,
                                          height: menuButtonHeight,
                                          onTap: () => Navigator.of(context)
                                              .pushNamed('/instructor'),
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

                    // Right rail: nickname chip, notifications, tool dock.
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            GamePressable(
                              onTap: () => showProfileModal(context),
                              child: PixelFrame(
                                fillColor: const Color(0xDD111B2E),
                                notchSize: 3,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 13,
                                ),
                                child: ConstrainedBox(
                                  constraints: BoxConstraints(
                                    maxWidth: screenWidth * 0.2,
                                  ),
                                  child: Text(
                                    state.nickname.toUpperCase(),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: NetTraceText.pixel(
                                      size: 11,
                                      color: NetTraceColors.gold,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            PixelIconSquareButton(
                              icon: PixelIconKind.bell,
                              tooltip: 'Notifications',
                              size: 42,
                              onTap: () => showNotificationsModal(context),
                            ),
                          ],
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
                                child: PixelFrame(
                                  fillColor: const Color(0xE0111B2E),
                                  notchSize: 4,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 10,
                                  ),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      PixelIconSquareButton(
                                        icon: PixelIconKind.notebook,
                                        tooltip: 'Notes',
                                        size: 44,
                                        onTap: () => showNoteModal(context),
                                      ),
                                      const _RailDivider(),
                                      PixelIconSquareButton(
                                        icon: PixelIconKind.profile,
                                        tooltip: 'Profile',
                                        size: 44,
                                        onTap: () => showProfileModal(context),
                                      ),
                                      const _RailDivider(),
                                      PixelIconSquareButton(
                                        icon: PixelIconKind.settings,
                                        tooltip: 'Settings',
                                        size: 44,
                                        onTap: () => showSettingsModal(context),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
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

  Widget _entrance(int order, Widget child) {
    return GameEntrance(
      from: const Offset(-23, 0),
      order: order,
      child: child,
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
        width: 32,
        height: 2,
        color: NetTraceColors.borderDim,
      ),
    );
  }
}
