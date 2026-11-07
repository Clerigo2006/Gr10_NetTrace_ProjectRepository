import 'package:flutter/material.dart';
import 'package:nettrace_development/widget/animated_background.dart';
import 'package:nettrace_development/widget/loading_bar_widget.dart';

class LoadAssetsScreen extends StatefulWidget {
  const LoadAssetsScreen({super.key});

  @override
  State<LoadAssetsScreen> createState() => _LoadAssetsScreenState();
}

class _LoadAssetsScreenState extends State<LoadAssetsScreen>
    with TickerProviderStateMixin {
  // Loading progress
  late final AnimationController _loadController;

  // Staggered entrance animations
  late final AnimationController _entranceController;
  late final Animation<double> _logoFade;
  late final Animation<double> _logoScale;
  late final Animation<double> _wordmarkFade;
  late final Animation<Offset> _wordmarkSlide;
  late final Animation<double> _ringFade;
  late final Animation<double> _taglineFade;

  // Gentle logo pulse (breathing glow)
  late final AnimationController _pulseController;
  late final Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();

    // ── Loading progress (5 seconds) ──
    _loadController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 5),
    );

    // ── Staggered entrance (total 2.5s) ──
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2500),
    );

    // Logo: fade + scale in (0% → 40%)
    _logoFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: const Interval(0.0, 0.4, curve: Curves.easeOut),
      ),
    );
    _logoScale = Tween<double>(begin: 0.6, end: 1.0).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: const Interval(0.0, 0.4, curve: Curves.easeOutBack),
      ),
    );

    // Circular ring: fade in (30% → 55%)
    _ringFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: const Interval(0.30, 0.55, curve: Curves.easeOut),
      ),
    );

    // Wordmark: fade + slide up (40% → 70%)
    _wordmarkFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: const Interval(0.40, 0.70, curve: Curves.easeOut),
      ),
    );
    _wordmarkSlide =
        Tween<Offset>(begin: const Offset(0, 0.3), end: Offset.zero).animate(
          CurvedAnimation(
            parent: _entranceController,
            curve: const Interval(0.40, 0.70, curve: Curves.easeOut),
          ),
        );

    // Tagline: fade in (65% → 90%)
    _taglineFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: const Interval(0.65, 0.9, curve: Curves.easeOut),
      ),
    );

    // Start entrance, then start loading when ring is ready
    _entranceController.forward().then((_) {
      if (mounted) {
        _loadController.forward();
      }
    });

    // Auto-navigate to login page once assets finished loading
    _loadController.addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) {
        Future.delayed(const Duration(milliseconds: 600), () {
          if (mounted) {
            Navigator.of(context).pushReplacementNamed('/login');
          }
        });
      }
    });

    // ── Gentle pulse for glow ──
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    );
    _pulseAnimation = Tween<double>(begin: 0.0, end: 6.0).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
    _pulseController.repeat(reverse: true);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Warm up and decode images in background cache to prevent frame drops
    precacheImage(
      const AssetImage('assets/logo/nettrace_icon.png'),
      context,
    );
    precacheImage(
      const AssetImage('assets/logo/nettrace_wordmark.png'),
      context,
    );
  }

  @override
  void dispose() {
    _loadController.dispose();
    _entranceController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: NetTraceBackground(
        showScrim: true,
        child: RepaintBoundary(
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Logo icon with Circular Loading Ring
                AnimatedBuilder(
                  animation: Listenable.merge([
                    _entranceController,
                    _loadController,
                    _pulseAnimation,
                  ]),
                  builder: (context, child) {
                    return Opacity(
                      opacity: _logoFade.value,
                      child: Transform.scale(
                        scale: _logoScale.value,
                        child: CircularLoadingRing(
                          progress: _loadController.value,
                          ringOpacity: _ringFade.value,
                          size: 190,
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
                    width: 130,
                    height: 130,
                    filterQuality: FilterQuality.medium,
                  ),
                ),

                const SizedBox(height: 16),

                // Wordmark (only updates during entrance animation)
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
                    width: 250,
                    filterQuality: FilterQuality.medium,
                  ),
                ),

                const SizedBox(height: 14),

                // Tagline (only updates during entrance animation)
                AnimatedBuilder(
                  animation: _entranceController,
                  builder: (context, child) {
                    return Opacity(
                      opacity: _taglineFade.value,
                      child: child,
                    );
                  },
                  child: const Text(
                    'Your CCNA path starts here',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 12,
                      letterSpacing: 1.2,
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
