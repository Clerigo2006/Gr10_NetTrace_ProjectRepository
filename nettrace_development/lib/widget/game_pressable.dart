import 'package:flutter/material.dart';

class GamePressable extends StatefulWidget {
  const GamePressable({super.key, required this.onTap, required this.child})
    : builder = null,
      hoverScale = 1.025,
      pressScale = 0.96;

  const GamePressable.builder({
    super.key,
    required this.onTap,
    required this.builder,
    this.hoverScale = 1.025,
    this.pressScale = 0.96,
  }) : child = null;

  final VoidCallback? onTap;
  final Widget? child;
  final Widget Function(bool hovered, bool pressed)? builder;
  final double hoverScale;
  final double pressScale;

  @override
  State<GamePressable> createState() => _GamePressableState();
}

class _GamePressableState extends State<GamePressable>
    with SingleTickerProviderStateMixin {
  static final _tapCurve = TweenSequence<double>([
    TweenSequenceItem(tween: Tween(begin: 1.0, end: 0.0), weight: 28),
    TweenSequenceItem(
      tween: Tween(
        begin: 0.0,
        end: 1.35,
      ).chain(CurveTween(curve: Curves.easeOutCubic)),
      weight: 46,
    ),
    TweenSequenceItem(tween: Tween(begin: 1.35, end: 1.0), weight: 26),
  ]);

  bool _hovered = false;
  bool _focused = false;
  bool _pressed = false;

  // Own the ticker for quick taps that end before a pressed frame can paint.
  late final AnimationController _tapController;

  @override
  void initState() {
    super.initState();
    _tapController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 185),
      value: 1,
    );
  }

  @override
  void dispose() {
    _tapController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null;
    final hovered = enabled && (_hovered || _focused);
    final pressed = enabled && _pressed;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final child = widget.builder?.call(hovered, pressed) ?? widget.child!;

    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        canRequestFocus: enabled,
        overlayColor: const WidgetStatePropertyAll(Colors.transparent),
        onHover: (value) => setState(() => _hovered = value),
        onFocusChange: (value) => setState(() => _focused = value),
        onHighlightChanged: (value) => setState(() => _pressed = value),
        onTap: enabled
            ? () {
                if (!reduceMotion) _tapController.forward(from: 0);
                widget.onTap!();
              }
            : null,
        child: reduceMotion || !enabled
            ? child
            : AnimatedScale(
                scale: pressed
                    ? widget.pressScale
                    : (hovered ? widget.hoverScale : 1),
                duration: const Duration(milliseconds: 145),
                curve: Curves.easeOutCubic,
                child: AnimatedBuilder(
                  animation: _tapController,
                  child: child,
                  builder: (_, child) {
                    final travel = pressed
                        ? 1.0
                        : _tapCurve.transform(_tapController.value);
                    return Transform.scale(
                      scale:
                          widget.pressScale + (1 - widget.pressScale) * travel,
                      transformHitTests: false,
                      child: child,
                    );
                  },
                ),
              ),
      ),
    );
  }
}
