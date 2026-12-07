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
  bool useSafeArea = true,
}) {
  return showDialog<T>(
    context: context,
    useSafeArea: useSafeArea,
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

Future<bool> showGameConfirmDialog({
  required BuildContext context,
  required String title,
  String? message,
  String cancelLabel = 'Cancel',
  required String confirmLabel,
  bool destructive = false,
}) async {
  final accent = destructive
      ? const Color(0xFFF87171)
      : const Color(0xFFF3A833);
  return await showGameDialog<bool>(
        context: context,
        barrierColor: Colors.black.withValues(alpha: 0.72),
        builder: (dialogContext) => Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 24,
            vertical: 16,
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Container(
              decoration: BoxDecoration(
                color: const Color(0xFF0D1526),
                border: Border.all(color: const Color(0xFF3B4D6B), width: 2),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: const BoxDecoration(
                      color: Color(0xFF13203A),
                      border: Border(
                        bottom: BorderSide(color: Color(0xFF2B3B56), width: 2),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          destructive
                              ? Icons.warning_amber_rounded
                              : Icons.help_outline,
                          color: accent,
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            title,
                            style: const TextStyle(
                              fontFamily: 'Silkscreen',
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (message != null && message.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
                      child: Text(
                        message,
                        style: const TextStyle(
                          color: Color(0xFFCBD5E1),
                          fontSize: 13,
                          height: 1.4,
                        ),
                      ),
                    ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton(
                          onPressed: () =>
                              Navigator.of(dialogContext).pop(false),
                          child: Text(cancelLabel),
                        ),
                        const SizedBox(width: 8),
                        FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: accent,
                            foregroundColor: const Color(0xFF090E1A),
                            shape: const RoundedRectangleBorder(),
                          ),
                          onPressed: () =>
                              Navigator.of(dialogContext).pop(true),
                          child: Text(confirmLabel),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ) ??
      false;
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
