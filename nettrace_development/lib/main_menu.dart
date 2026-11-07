import 'package:flutter/material.dart';
import 'package:nettrace_development/widget/animated_background.dart';
import 'package:nettrace_development/widget/game_button.dart';
import 'package:nettrace_development/widget/nettrace_branding.dart';

class MainMenu extends StatefulWidget {
  const MainMenu({super.key});

  @override
  State<MainMenu> createState() => _MainMenuState();
}

class _MainMenuState extends State<MainMenu> {
  void _safePrecache(String assetPath) {
    precacheImage(
      AssetImage(assetPath),
      context,
      onError: (exception, stackTrace) {
        // Silently catch missing or pending asset bundles during hot reload
      },
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Pre-cache interactive buttons directly from their subfolders
    const List<String> buttonAssets = [
      'assets/buttons_icon/header_buttons/notes.png',
      'assets/buttons_icon/header_buttons/profile.png',
      'assets/buttons_icon/header_buttons/settings.png',
      'assets/buttons_icon/continue_buttons/continue_defualt.png',
      'assets/buttons_icon/continue_buttons/continue_pressed.png',
      'assets/buttons_icon/load_game_buttons/loadGame_defualt.png',
      'assets/buttons_icon/load_game_buttons/loadGame_hovered.png',
      'assets/buttons_icon/load_game_buttons/loadGame_pressed.png',
      'assets/buttons_icon/start_game_buttons/startGame_defualt.png',
      'assets/buttons_icon/start_game_buttons/startGame_hovered.png',
      'assets/buttons_icon/start_game_buttons/startGame_pressed.png',
      'assets/buttons_icon/sandbox_buttons/sandbox_default.png',
      'assets/buttons_icon/sandbox_buttons/sandbox_hovered.png',
      'assets/buttons_icon/sandbox_buttons/sandbox_pressed.png',
      'assets/buttons_icon/instructor_mode_buttons/instructorMode_defualt.png',
      'assets/buttons_icon/instructor_mode_buttons/instructorMode_hovered.png',
      'assets/buttons_icon/instructor_mode_buttons/instructorMode_pressed.png',
    ];

    for (final asset in buttonAssets) {
      _safePrecache(asset);
    }
  }

  @override
  Widget build(BuildContext context) {
    final Size screenSize = MediaQuery.of(context).size;
    final double screenWidth = screenSize.width;

    // ── Exact Proportions extracted 1:1 from the 1024x478 Wireframe ──
    // In the wireframe (991px content width):
    // - Logo left padding = 98px (approx 9.9% of screen width)
    // - Menu buttons start at X = 112px (an exact 14px indent relative to the logo)
    // - Top-right action icons padding = 56px from right edge
    // - Menu button width = 250px
    // - Logo icon = 56-58px height, wordmark = 30-32px height
    final double leftPadding =
        (screenWidth * (20.0 / 991.0)).clamp(20.0, 98.0);
    final double buttonIndent =
        (screenWidth * (30.0 / 991.0)).clamp(8.0, 14.0);
    final double rightPadding =
        (screenWidth * (56.0 / 991.0)).clamp(28.0, 56.0);
    final double menuButtonWidth =
        (screenWidth * (250.0 / 991.0)).clamp(220.0, 250.0);
    final double logoIconSize =
        (screenWidth * (58.0 / 991.0)).clamp(46.0, 58.0);
    final double wordmarkHeight =
        (screenWidth * (32.0 / 991.0)).clamp(26.0, 32.0);

    return Scaffold(
      backgroundColor: Colors.black,
      body: NetTraceBackground(
        // User specification: No scrim on Main Menu for bright, vibrant view
        showScrim: false,
        child: SafeArea(
          child: Padding(
            padding: EdgeInsets.only(
              left: leftPadding,
              right: rightPadding,
              top: 18,
              bottom: 12,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Top Bar: Logo on Left, Action Icons on Right ──
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // Horizontal Logo & Wordmark
                    NetTraceBranding.horizontal(
                      iconSize: logoIconSize,
                      wordmarkHeight: wordmarkHeight,
                    ),

                    // Top-Right Header Icons (Note, Profile, Settings with uniform slot and height)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        SizedBox(
                          width: 50,
                          height: 42,
                          child: Center(
                            child: GameButton(
                              defaultAsset:
                                  'assets/buttons_icon/header_buttons/notes.png',
                              height: 42,
                              scaleOnHover: 1.08,
                              scaleOnPress: 0.94,
                              onTap: () {
                                // Notes action
                              },
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        SizedBox(
                          width: 50,
                          height: 42,
                          child: Center(
                            child: GameButton(
                              defaultAsset:
                                  'assets/buttons_icon/header_buttons/profile.png',
                              height: 42,
                              scaleOnHover: 1.08,
                              scaleOnPress: 0.94,
                              onTap: () {
                                // Profile action
                              },
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        SizedBox(
                          width: 50,
                          height: 42,
                          child: Center(
                            child: GameButton(
                              defaultAsset:
                                  'assets/buttons_icon/header_buttons/settings.png',
                              height: 42,
                              scaleOnHover: 1.08,
                              scaleOnPress: 0.94,
                              onTap: () {
                                // Settings action
                              },
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),

                const Spacer(flex: 2),

                // ── Left Stack of Menu Buttons (indented exactly 14px relative to logo) ──
                Padding(
                  padding: EdgeInsets.only(left: buttonIndent, bottom: 6),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // 1. CONTINUE
                      GameButton(
                        defaultAsset:
                            'assets/buttons_icon/continue_buttons/continue_defualt.png',
                        hoveredAsset:
                            'assets/buttons_icon/continue_buttons/continue_defualt.png',
                        pressedAsset:
                            'assets/buttons_icon/continue_buttons/continue_pressed.png',
                        width: menuButtonWidth,
                        scaleOnHover: 1.02,
                        scaleOnPress: 0.97,
                        onTap: () {
                          // Continue action
                        },
                      ),
                      const SizedBox(height: 8),

                      // 2. LOAD GAME
                      GameButton(
                        defaultAsset:
                            'assets/buttons_icon/load_game_buttons/loadGame_defualt.png',
                        hoveredAsset:
                            'assets/buttons_icon/load_game_buttons/loadGame_hovered.png',
                        pressedAsset:
                            'assets/buttons_icon/load_game_buttons/loadGame_pressed.png',
                        width: menuButtonWidth,
                        scaleOnHover: 1.02,
                        scaleOnPress: 0.97,
                        onTap: () {
                          // Load Game action
                        },
                      ),
                      const SizedBox(height: 8),

                      // 3. START GAME
                      GameButton(
                        defaultAsset:
                            'assets/buttons_icon/start_game_buttons/startGame_defualt.png',
                        hoveredAsset:
                            'assets/buttons_icon/start_game_buttons/startGame_hovered.png',
                        pressedAsset:
                            'assets/buttons_icon/start_game_buttons/startGame_pressed.png',
                        width: menuButtonWidth,
                        scaleOnHover: 1.02,
                        scaleOnPress: 0.97,
                        onTap: () {
                          // Start Game action
                        },
                      ),
                      const SizedBox(height: 8),

                      // 4. SANDBOX
                      GameButton(
                        defaultAsset:
                            'assets/buttons_icon/sandbox_buttons/sandbox_default.png',
                        hoveredAsset:
                            'assets/buttons_icon/sandbox_buttons/sandbox_hovered.png',
                        pressedAsset:
                            'assets/buttons_icon/sandbox_buttons/sandbox_pressed.png',
                        width: menuButtonWidth,
                        scaleOnHover: 1.02,
                        scaleOnPress: 0.97,
                        onTap: () {
                          // Sandbox action
                        },
                      ),
                      const SizedBox(height: 8),

                      // 5. INSTRUCTOR MODE
                      GameButton(
                        defaultAsset:
                            'assets/buttons_icon/instructor_mode_buttons/instructorMode_defualt.png',
                        hoveredAsset:
                            'assets/buttons_icon/instructor_mode_buttons/instructorMode_hovered.png',
                        pressedAsset:
                            'assets/buttons_icon/instructor_mode_buttons/instructorMode_pressed.png',
                        width: menuButtonWidth,
                        scaleOnHover: 1.02,
                        scaleOnPress: 0.97,
                        onTap: () {
                          // Instructor Mode action
                        },
                      ),
                    ],
                  ),
                ),

                const Spacer(flex: 2),

                // ── Bottom-Right Version Number ──
                const Align(
                  alignment: Alignment.bottomRight,
                  child: Padding(
                    padding: EdgeInsets.only(right: 8, bottom: 2),
                    child: Text(
                      'V.0.0.1',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 1.0,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
