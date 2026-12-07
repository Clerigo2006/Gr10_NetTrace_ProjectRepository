import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:nettrace_development/services/auth_service.dart';
import 'package:nettrace_development/services/player_database_service.dart';
import 'package:nettrace_development/widget/animated_background.dart';
import 'package:nettrace_development/widget/loading_bar_widget.dart';

class LoadAssetsScreen extends StatefulWidget {
  const LoadAssetsScreen({super.key});

  @override
  State<LoadAssetsScreen> createState() => _LoadAssetsScreenState();
}

class _LoadAssetsScreenState extends State<LoadAssetsScreen>
    with TickerProviderStateMixin {
  static const List<String> _criticalAssets = [
    'assets/logo/nettrace_icon.png',
    'assets/logo/nettrace_wordmark.png',
    'assets/background_assets/Scrim.png',
    'assets/buttons_icon/header_buttons/notes.png',
    'assets/buttons_icon/header_buttons/profile.png',
    'assets/buttons_icon/header_buttons/settings.png',
    'assets/buttons_icon/start_game_buttons/startGame_default.png',
    'assets/buttons_icon/start_game_buttons/startGame_hovered.png',
    'assets/buttons_icon/continue_buttons/continue_default.png',
    'assets/buttons_icon/load_game_buttons/loadGame_default.png',
    'assets/buttons_icon/sandbox_buttons/sandbox_default.png',
    'assets/buttons_icon/instructor_mode_buttons/instructorMode_default.png',
  ];

  late final AnimationController _entranceController;
  late final Animation<double> _logoFade;
  late final Animation<double> _logoScale;
  late final Animation<double> _wordmarkFade;
  late final Animation<Offset> _wordmarkSlide;
  late final Animation<double> _ringFade;
  late final Animation<double> _taglineFade;

  late final AnimationController _pulseController;
  late final Animation<double> _pulseAnimation;

  bool _startupStarted = false;
  double _loadProgress = 0;
  Object? _loadingError;

  @override
  void initState() {
    super.initState();

    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );

    _logoFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: const Interval(0.0, 0.45, curve: Curves.easeOut),
      ),
    );
    _logoScale = Tween<double>(begin: 0.72, end: 1.0).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: const Interval(0.0, 0.45, curve: Curves.easeOutBack),
      ),
    );

    _ringFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: const Interval(0.25, 0.55, curve: Curves.easeOut),
      ),
    );

    _wordmarkFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: const Interval(0.35, 0.75, curve: Curves.easeOut),
      ),
    );
    _wordmarkSlide =
        Tween<Offset>(begin: const Offset(0, 0.25), end: Offset.zero).animate(
          CurvedAnimation(
            parent: _entranceController,
            curve: const Interval(0.35, 0.75, curve: Curves.easeOut),
          ),
        );

    _taglineFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: const Interval(0.60, 1.0, curve: Curves.easeOut),
      ),
    );

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    );
    _pulseAnimation = Tween<double>(begin: 0.0, end: 6.0).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
    _pulseController.repeat(reverse: true);

    _entranceController.forward();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _startStartup();
  }

  void _startStartup() {
    if (_startupStarted) return;
    _startupStarted = true;
    unawaited(_loadAssetsAndRestoreSession());
  }

  Future<void> _loadAssetsAndRestoreSession() async {
    try {
      var loadedAssets = 0;
      for (final assetPath in _criticalAssets) {
        await rootBundle.load(assetPath);
        if (!mounted) return;
        unawaited(
          precacheImage(
            AssetImage(assetPath),
            context,
            onError: (exception, stackTrace) {
              debugPrint(
                'Splash image cache failed for $assetPath: $exception',
              );
            },
          ),
        );
        loadedAssets++;
        setState(() {
          _loadProgress = loadedAssets / (_criticalAssets.length + 1);
        });
      }

      final restored = await AuthService.instance
          .restoreSignedInSessionIfAvailable();
      if (!mounted) return;
      setState(() => _loadProgress = 1);
      final hasSession = PlayerDatabaseService.instance.activeUid != null;
      Navigator.of(context).pushReplacementNamed(
        restored ? '/main-menu' : hasSession ? '/account-setup' : '/login',
      );
    } catch (error, stackTrace) {
      debugPrint('NetTrace startup failed: $error\n$stackTrace');
      if (!mounted) return;
      setState(() => _loadingError = error);
    }
  }

  void _retryStartup() {
    setState(() {
      _startupStarted = false;
      _loadProgress = 0;
      _loadingError = null;
    });
    _startStartup();
  }

  @override
  void dispose() {
    _entranceController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: _loadingError == null
          ? NetTraceBackground(showScrim: true, child: _buildLoadingContent())
          : SafeArea(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.error_outline,
                        color: Color(0xFFF59E0B),
                        size: 42,
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'NETTRACE COULD NOT START',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: 'Silkscreen',
                          color: Colors.white,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        _loadingError is ProfileRestoreException
                            ? 'Could not load your saved profile. Check your connection, then retry.'
                            : 'Check the app files, then try again.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Color(0xFFCBD5E1)),
                      ),
                      const SizedBox(height: 18),
                      FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFFF3A833),
                          foregroundColor: const Color(0xFF090E1A),
                          shape: const RoundedRectangleBorder(),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 12,
                          ),
                        ),
                        onPressed: _retryStartup,
                        child: const Text(
                          'RETRY',
                          style: TextStyle(
                            fontFamily: 'Silkscreen',
                            fontWeight: FontWeight.w700,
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

  Widget _buildLoadingContent() {
    return SafeArea(
      child: RepaintBoundary(
        child: Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  AnimatedBuilder(
                    animation: Listenable.merge([
                      _entranceController,
                      _pulseAnimation,
                    ]),
                    builder: (context, child) {
                      return Opacity(
                        opacity: _logoFade.value,
                        child: Transform.scale(
                          scale: _logoScale.value,
                          child: CircularLoadingRing(
                            progress: _loadProgress,
                            ringOpacity: _ringFade.value,
                            size: 176,
                            strokeWidth: 6,
                            segmentCount: 24,
                            gapDegrees: 5,
                            glowSpread: _pulseAnimation.value,
                            child: child!,
                          ),
                        ),
                      );
                    },
                    child: Image.asset(
                      'assets/logo/nettrace_icon.png',
                      width: 118,
                      height: 118,
                      filterQuality: FilterQuality.none,
                    ),
                  ),
                  const SizedBox(height: 16),
                  AnimatedBuilder(
                    animation: _entranceController,
                    builder: (context, child) {
                      return SlideTransition(
                        position: _wordmarkSlide,
                        child: Opacity(
                          opacity: _wordmarkFade.value,
                          child: child,
                        ),
                      );
                    },
                    child: Image.asset(
                      'assets/logo/nettrace_wordmark.png',
                      width: 240,
                      filterQuality: FilterQuality.none,
                    ),
                  ),
                  const SizedBox(height: 12),
                  AnimatedBuilder(
                    animation: _entranceController,
                    builder: (context, _) {
                      final percent = (_loadProgress * 100).round();
                      return Opacity(
                        opacity: _taglineFade.value,
                        child: Column(
                          children: [
                            const Text(
                              'YOUR CCNA PATH STARTS HERE',
                              style: TextStyle(
                                fontFamily: 'Silkscreen',
                                color: Color(0xFFE2E8F0),
                                fontSize: 11,
                                letterSpacing: 1.0,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'LOADING $percent%',
                              style: const TextStyle(
                                fontFamily: 'Silkscreen',
                                color: Color(0xFF94A3B8),
                                fontSize: 10,
                                letterSpacing: 1.0,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
