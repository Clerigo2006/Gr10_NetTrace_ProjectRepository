import 'package:flutter/material.dart';
import 'package:nettrace_development/theme/nettrace_theme.dart';

/// Rectangle with one-step stepped corners, drawn on whole-pixel edges.
Path pixelSteppedPath(Rect r, double step) {
  final double maxStep = (r.shortestSide / 2) - 1;
  final double s = maxStep <= 0 ? 0 : step.clamp(0.0, maxStep).toDouble();
  return Path()
    ..moveTo(r.left + s, r.top)
    ..lineTo(r.right - s, r.top)
    ..lineTo(r.right - s, r.top + s)
    ..lineTo(r.right, r.top + s)
    ..lineTo(r.right, r.bottom - s)
    ..lineTo(r.right - s, r.bottom - s)
    ..lineTo(r.right - s, r.bottom)
    ..lineTo(r.left + s, r.bottom)
    ..lineTo(r.left + s, r.bottom - s)
    ..lineTo(r.left, r.bottom - s)
    ..lineTo(r.left, r.top + s)
    ..lineTo(r.left + s, r.top + s)
    ..close();
}

/// Pixel-corner frame: hard drop shadow, top highlight, bottom shade and
/// optional accent tabs. Shared by panels, buttons and chips.
class PixelFramePainter extends CustomPainter {
  const PixelFramePainter({
    required this.fillColor,
    required this.borderColor,
    this.notchSize = 4,
    this.borderWidth = 2,
    this.accentColor,
    this.glowColor,
    this.shadow = true,
  });

  final Color fillColor;
  final Color borderColor;
  final double notchSize;
  final double borderWidth;
  final Color? accentColor;
  final Color? glowColor;
  final bool shadow;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width < 8 || size.height < 8) return;
    final double step = (notchSize * 1.5).roundToDouble();
    final double bw = borderWidth;
    final Rect rect = Rect.fromLTWH(
      bw / 2,
      bw / 2,
      size.width - bw,
      size.height - bw,
    );
    final Path frame = pixelSteppedPath(rect, step);

    if (glowColor != null) {
      canvas.drawPath(
        frame,
        Paint()
          ..color = glowColor!
          ..maskFilter = const MaskFilter.blur(BlurStyle.outer, 8),
      );
    }
    if (shadow) {
      canvas.drawPath(
        frame.shift(const Offset(0, 3)),
        Paint()
          ..color = const Color(0x99000000)
          ..isAntiAlias = false,
      );
    }
    canvas.drawPath(
      frame,
      Paint()
        ..color = fillColor
        ..style = PaintingStyle.fill
        ..isAntiAlias = false,
    );

    final double innerLeft = bw + step;
    final double innerWidth = size.width - 2 * (bw + step);
    if (innerWidth > 4) {
      canvas.drawRect(
        Rect.fromLTWH(innerLeft, bw, innerWidth, 1),
        Paint()
          ..color = const Color(0x1FFFFFFF)
          ..isAntiAlias = false,
      );
      canvas.drawRect(
        Rect.fromLTWH(innerLeft, size.height - bw - 2, innerWidth, 2),
        Paint()
          ..color = const Color(0x33000000)
          ..isAntiAlias = false,
      );
    }

    if (accentColor != null && innerWidth > 28) {
      final Paint accent = Paint()
        ..color = accentColor!
        ..isAntiAlias = false;
      canvas.drawRect(Rect.fromLTWH(innerLeft + 2, bw, 20, 2), accent);
      canvas.drawRect(
        Rect.fromLTWH(size.width - innerLeft - 22, size.height - bw - 2, 20, 2),
        accent,
      );
    }

    canvas.drawPath(
      frame,
      Paint()
        ..color = borderColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = bw
        ..strokeJoin = StrokeJoin.miter
        ..isAntiAlias = false,
    );
  }

  @override
  bool shouldRepaint(covariant PixelFramePainter old) {
    return old.fillColor != fillColor ||
        old.borderColor != borderColor ||
        old.notchSize != notchSize ||
        old.borderWidth != borderWidth ||
        old.accentColor != accentColor ||
        old.glowColor != glowColor ||
        old.shadow != shadow;
  }
}

/// Convenience wrapper that paints a [PixelFramePainter] behind [child].
class PixelFrame extends StatelessWidget {
  const PixelFrame({
    super.key,
    required this.child,
    this.fillColor = NetTraceColors.panel,
    this.borderColor = NetTraceColors.border,
    this.notchSize = 3,
    this.borderWidth = 2,
    this.accentColor,
    this.glowColor,
    this.shadow = true,
    this.padding = EdgeInsets.zero,
  });

  final Widget child;
  final Color fillColor;
  final Color borderColor;
  final double notchSize;
  final double borderWidth;
  final Color? accentColor;
  final Color? glowColor;
  final bool shadow;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: PixelFramePainter(
        fillColor: fillColor,
        borderColor: borderColor,
        notchSize: notchSize,
        borderWidth: borderWidth,
        accentColor: accentColor,
        glowColor: glowColor,
        shadow: shadow,
      ),
      child: Padding(padding: padding, child: child),
    );
  }
}
