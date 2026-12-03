import 'package:flutter/material.dart';
import 'package:nettrace_development/state/app_state.dart';

/// Animated laboratory background with GPU-translated horizontal panning
/// and an optional dark scrim overlay. Respects the global motion toggle.
class NetTraceBackground extends StatefulWidget {
  const NetTraceBackground({
    super.key,
    this.showScrim = true,
    required this.child,
  });

  final bool showScrim;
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

    NetTraceAppState.instance.addListener(_syncMotionState);
    if (NetTraceAppState.instance.backgroundMotion) {
      _panController.repeat(reverse: true);
    }
  }

  void _syncMotionState() {
    if (!mounted) return;
    if (NetTraceAppState.instance.backgroundMotion) {
      if (!_panController.isAnimating) {
        _panController.repeat(reverse: true);
      }
    } else {
      _panController.stop();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    precacheImage(
      const AssetImage('assets/background_assets/NetTrace_lab_storm.gif'),
      context,
      onError: (exception, stackTrace) {},
    );
    if (widget.showScrim) {
      precacheImage(
        const AssetImage('assets/background_assets/Scrim.png'),
        context,
        onError: (exception, stackTrace) {},
      );
    }
  }

  @override
  void dispose() {
    NetTraceAppState.instance.removeListener(_syncMotionState);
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

              if (widget.showScrim)
                const Positioned.fill(
                  child: RepaintBoundary(
                    child: Image(
                      image: AssetImage('assets/background_assets/Scrim.png'),
                      fit: BoxFit.cover,
                    ),
                  ),
                ),

              widget.child,
            ],
          );
        },
      ),
    );
  }
}
