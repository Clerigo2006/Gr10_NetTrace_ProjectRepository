import 'package:flutter/material.dart';

const _dialogAnimation = AnimationStyle(
  duration: Duration(milliseconds: 200),
  reverseDuration: Duration(milliseconds: 150),
  curve: Curves.easeOutCubic,
  reverseCurve: Curves.easeInCubic,
);

Duration gameMotionDuration(BuildContext context, Duration duration) =>
    MediaQuery.disableAnimationsOf(context) ? Duration.zero : duration;

class GamePageTransitions extends PageTransitionsBuilder {
  const GamePageTransitions({this.reduceMotion = false});

  final bool reduceMotion;

  @override
  Duration get transitionDuration =>
      reduceMotion ? Duration.zero : const Duration(milliseconds: 280);

  @override
  Duration get reverseTransitionDuration =>
      reduceMotion ? Duration.zero : const Duration(milliseconds: 210);

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (reduceMotion || MediaQuery.disableAnimationsOf(context)) return child;

    final progress = animation.drive(CurveTween(curve: Curves.easeInOutCubic));
    return FadeTransition(
      opacity: progress,
      child: SlideTransition(
        position: progress.drive(
          Tween(begin: const Offset(0.065, 0), end: Offset.zero),
        ),
        child: child,
      ),
    );
  }
}

Future<T?> showGameDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  Color? barrierColor,
  bool barrierDismissible = true,
}) {
  return showDialog<T>(
    context: context,
    builder: (context) {
      final child = builder(context);
      if (MediaQuery.disableAnimationsOf(context)) return child;
      final progress = ModalRoute.of(context)!.animation!
          .drive(CurveTween(curve: Curves.easeOutCubic));
      return _GamePopupMotion(animation: progress, child: child);
    },
    barrierColor: barrierColor,
    barrierDismissible: barrierDismissible,
    animationStyle: MediaQuery.disableAnimationsOf(context)
        ? AnimationStyle.noAnimation
        : _dialogAnimation,
  );
}

Future<T?> showGameOverlay<T>({
  required BuildContext context,
  required String barrierLabel,
  required WidgetBuilder builder,
  Color barrierColor = Colors.transparent,
  Duration duration = const Duration(milliseconds: 180),
}) {
  return showGeneralDialog<T>(
    context: context,
    barrierLabel: barrierLabel,
    barrierColor: barrierColor,
    transitionDuration: gameMotionDuration(context, duration),
    pageBuilder: (context, _, _) => builder(context),
    transitionBuilder: (_, animation, _, child) {
      final fade = animation.drive(
        CurveTween(curve: Curves.easeOutCubic),
      );
      final slide = animation
          .drive(CurveTween(curve: Curves.easeOutCubic))
          .drive(
            Tween<Offset>(
              begin: const Offset(0, 0.035),
              end: Offset.zero,
            ),
          );
      final scale = animation
          .drive(CurveTween(curve: Curves.easeOutBack))
          .drive(Tween<double>(begin: 0.94, end: 1));

      return FadeTransition(
        opacity: fade,
        child: SlideTransition(
          position: slide,
          child: ScaleTransition(scale: scale, child: child),
        ),
      );
    },
  );
}

class _GamePopupMotion extends StatelessWidget {
  const _GamePopupMotion({required this.animation, required this.child});

  final Animation<double> animation;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      child: child,
      builder: (_, child) => Transform.translate(
        offset: Offset(0, 18 * (1 - animation.value)),
        child: Transform.scale(
          scale: 0.965 + 0.035 * animation.value,
          child: child,
        ),
      ),
    );
  }
}

class GameEntrance extends StatelessWidget {
  const GameEntrance({
    super.key,
    required this.child,
    this.from = const Offset(0, 20),
    this.order = 0,
    this.scale = 0.985,
  });

  final Widget child;
  final Offset from;
  final int order;
  final double scale;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    const travelTime = 290;
    final delay = order * 34;
    final duration = delay + travelTime;
    final curve = Interval(delay / duration, 1, curve: Curves.easeOutCubic);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: duration),
      child: child,
      builder: (_, value, child) {
        final progress = curve.transform(value);
        return Transform.translate(
          offset: from * (1 - progress),
          transformHitTests: false,
          child: Transform.scale(
            scale: scale + (1 - scale) * progress,
            transformHitTests: false,
            child: Opacity(
              opacity: (0.35 + 1.35 * progress).clamp(0.0, 1.0),
              child: child,
            ),
          ),
        );
      },
    );
  }
}

class GameDrawer extends StatelessWidget {
  const GameDrawer({
    super.key,
    required this.open,
    required this.child,
    this.alignment = Alignment.bottomCenter,
  });

  final bool open;
  final Widget child;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(end: open ? 1 : 0),
      duration: gameMotionDuration(context, const Duration(milliseconds: 210)),
      curve: Curves.easeInOutCubic,
      child: ExcludeFocus(
        excluding: !open,
        child: ExcludeSemantics(
          excluding: !open,
          child: IgnorePointer(ignoring: !open, child: child),
        ),
      ),
      builder: (_, value, child) {
        if (!open && value == 0) return const SizedBox.shrink();
        return ClipRect(
          child: Align(alignment: alignment, heightFactor: value, child: child),
        );
      },
    );
  }
}

class GameContentTransition extends StatelessWidget {
  const GameContentTransition({
    super.key,
    required this.selection,
    required this.child,
  });

  final Object selection;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: gameMotionDuration(context, const Duration(milliseconds: 145)),
      switchInCurve: Curves.easeOutCubic,
      layoutBuilder: (current, _) => current ?? const SizedBox.shrink(),
      transitionBuilder: (child, animation) => SlideTransition(
        position: animation.drive(
          Tween(begin: const Offset(0.022, 0), end: Offset.zero),
        ),
        transformHitTests: false,
        child: FadeTransition(
          opacity: animation.drive(Tween(begin: 0.55, end: 1.0)),
          alwaysIncludeSemantics: true,
          child: child,
        ),
      ),
      child: KeyedSubtree(key: ValueKey(selection), child: child),
    );
  }
}
