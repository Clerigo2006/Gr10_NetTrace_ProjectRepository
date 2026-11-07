import 'package:flutter/material.dart';

/// Reusable animated laboratory background with smooth, GPU-accelerated
/// ambient horizontal panning and an optional dark scrim vignette.
class NetTraceBackground extends StatefulWidget {
  const NetTraceBackground({
    super.key,
    this.showScrim = true,
    required this.child,
  });

  /// Whether to display the dark vignette overlay (true for splash/auth, false for main menu).
  final bool showScrim;

  /// Foreground content rendered on top of the background.
  final Widget child;

  @override
  State<NetTraceBackground> createState() => _NetTraceBackgroundState();
}

class _NetTraceBackgroundState extends State<NetTraceBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _panController;
  late final Animation<double> _panAnimation;

  @override
  void initState() {
    super.initState();
    _panController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 40),
    );
    _panAnimation = CurvedAnimation(
      parent: _panController,
      curve: Curves.easeInOut,
    );
    _panController.repeat(reverse: true);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    precacheImage(
      const AssetImage('assets/background_assets/NetTrace_lab_storm.gif'),
      context,
    );
    if (widget.showScrim) {
      precacheImage(
        const AssetImage('assets/background_assets/Scrim.png'),
        context,
      );
    }
  }

  @override
  void dispose() {
    _panController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final Size screenSize = MediaQuery.of(context).size;

    return ClipRect(
      child: LayoutBuilder(
        builder: (context, constraints) {
          const double gifAspectRatio = 1024.0 / 253.0;

          // Stable dimensions using full viewport so keyboard or resize doesn't warp image
          final double fullHeight = screenSize.height;
          final double fullWidth = screenSize.width;

          double renderHeight = fullHeight;
          double renderWidth = renderHeight * gifAspectRatio;

          if (renderWidth < fullWidth * 1.15) {
            renderWidth = fullWidth * 1.15;
            renderHeight = renderWidth / gifAspectRatio;
          }

          final double maxOffset = renderWidth - fullWidth;
          final double topOffset = (fullHeight - renderHeight) / 2;

          return Stack(
            children: [
              // ── Layer 1: Panning GIF (isolated GPU matrix translation) ──
              Positioned(
                left: 0,
                top: topOffset,
                width: renderWidth,
                height: renderHeight,
                child: RepaintBoundary(
                  child: AnimatedBuilder(
                    animation: _panAnimation,
                    builder: (context, child) {
                      return Transform.translate(
                        offset: Offset(-maxOffset * _panAnimation.value, 0),
                        child: child,
                      );
                    },
                    child: Image.asset(
                      'assets/background_assets/NetTrace_lab_storm.gif',
                      fit: BoxFit.cover,
                      gaplessPlayback: true,
                    ),
                  ),
                ),
              ),

              // ── Layer 2: Optional Scrim Overlay ──
              if (widget.showScrim)
                const Positioned.fill(
                  child: RepaintBoundary(
                    child: Image(
                      image: AssetImage('assets/background_assets/Scrim.png'),
                      fit: BoxFit.cover,
                    ),
                  ),
                ),

              // ── Layer 3: Foreground UI ──
              widget.child,
            ],
          );
        },
      ),
    );
  }
}

