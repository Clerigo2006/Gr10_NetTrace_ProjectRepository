import 'dart:math';
import 'package:flutter/material.dart';

/// Circular segmented loading ring that wraps around the NetTrace logo.
class CircularLoadingRing extends StatelessWidget {
  const CircularLoadingRing({
    super.key,
    required this.progress,
    required this.child,
    this.size = 180,
    this.segmentCount = 24,
    this.strokeWidth = 6,
    this.gapDegrees = 5,
    this.glowSpread = 0,
    this.ringOpacity = 1.0,
  });

  final double progress;
  final Widget child;
  final double size;
  final int segmentCount;
  final double strokeWidth;
  final double gapDegrees;
  final double glowSpread;
  final double ringOpacity;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned.fill(
            child: RepaintBoundary(
              child: Opacity(
                opacity: ringOpacity.clamp(0.0, 1.0),
                child: CustomPaint(
                  painter: _CircularSegmentPainter(
                    progress: progress,
                    segmentCount: segmentCount,
                    strokeWidth: strokeWidth,
                    gapDegrees: gapDegrees,
                    glowSpread: glowSpread,
                  ),
                ),
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

class _CircularSegmentPainter extends CustomPainter {
  _CircularSegmentPainter({
    required this.progress,
    required this.segmentCount,
    required this.strokeWidth,
    required this.gapDegrees,
    required this.glowSpread,
  });

  final double progress;
  final int segmentCount;
  final double strokeWidth;
  final double gapDegrees;
  final double glowSpread;

  // Indigo frame palette matching nettrace_icon.png
  static const Color _filledColor = Color(0xFF5C6BC0);
  static const Color _emptyColor = Color(0xFF2B2D42);
  static const Color _glowColor = Color(0xFF7986CB);

  static final Paint _emptyPaint = Paint()
    ..color = _emptyColor
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.butt;

  static final Paint _filledPaint = Paint()
    ..color = _filledColor
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.butt;

  static final Paint _glowPaint = Paint()
    ..color = _glowColor.withValues(alpha: 0.28)
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.butt;

  @override
  void paint(Canvas canvas, Size size) {
    final double radius = (size.shortestSide / 2) - (strokeWidth / 2) - 2;
    final Offset center = Offset(size.width / 2, size.height / 2);

    final double totalGapRadians = segmentCount * gapDegrees * (pi / 180);
    final double availableRadians = 2 * pi - totalGapRadians;
    final double segmentRadians = availableRadians / segmentCount;
    final double gapRadians = gapDegrees * (pi / 180);

    final int filledCount =
        (progress * segmentCount).ceil().clamp(0, segmentCount);

    _emptyPaint.strokeWidth = strokeWidth;
    _filledPaint.strokeWidth = strokeWidth;
    _glowPaint.strokeWidth = strokeWidth + 2.0 + (glowSpread > 0 ? 2.0 : 0.0);

    final Rect arcRect = Rect.fromCircle(center: center, radius: radius);

    double currentAngle = -pi / 2;

    for (int i = 0; i < segmentCount; i++) {
      final bool isFilled = i < filledCount;

      if (isFilled) {
        canvas.drawArc(
          arcRect,
          currentAngle,
          segmentRadians,
          false,
          _glowPaint,
        );
        canvas.drawArc(
          arcRect,
          currentAngle,
          segmentRadians,
          false,
          _filledPaint,
        );
      } else {
        canvas.drawArc(
          arcRect,
          currentAngle,
          segmentRadians,
          false,
          _emptyPaint,
        );
      }

      currentAngle += segmentRadians + gapRadians;
    }
  }

  @override
  bool shouldRepaint(_CircularSegmentPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.glowSpread != glowSpread ||
        oldDelegate.segmentCount != segmentCount ||
        oldDelegate.strokeWidth != strokeWidth ||
        oldDelegate.gapDegrees != gapDegrees;
  }
}
