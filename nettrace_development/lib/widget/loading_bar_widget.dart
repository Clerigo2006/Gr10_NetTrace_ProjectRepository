import 'dart:math';
import 'package:flutter/material.dart';

/// A circular segmented loading ring that wraps around a child widget (e.g. a logo).
/// Progress fills clockwise from the top as individual arc segments.
class CircularLoadingRing extends StatelessWidget {
  const CircularLoadingRing({
    super.key,
    required this.progress,
    required this.child,
    this.size = 180,
    this.segmentCount = 24,
    this.strokeWidth = 5,
    this.gapDegrees = 4,
    this.ringPadding = 16,
    this.glowSpread = 0,
    this.ringOpacity = 1.0,
  });

  /// Loading progress from 0.0 to 1.0.
  final double progress;

  /// The widget to display in the center (e.g. logo image).
  final Widget child;

  /// Overall size of the ring (diameter).
  final double size;

  /// Number of arc segments around the circle.
  final int segmentCount;

  /// Thickness of each arc segment.
  final double strokeWidth;

  /// Gap in degrees between each segment.
  final double gapDegrees;

  /// Space between the ring and the child.
  final double ringPadding;

  /// Extra glow spread radius (animated externally for pulse effect).
  final double glowSpread;

  /// Opacity of the outer ring segments (independent of the child).
  final double ringOpacity;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // The circular ring (painted via CustomPaint with dedicated opacity and isolated repaint boundary)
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
          // The child widget (logo) centered inside the ring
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

  // Colours matching the game's blue/indigo theme
  static const Color _filledColor = Color(0xFF5C6BC0);
  static const Color _emptyColor = Color(0xFF2B2D42);
  static const Color _glowColor = Color(0xFF7986CB);

  static final Paint _emptyPaint = Paint()
    ..color = _emptyColor
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round;

  static final Paint _filledPaint = Paint()
    ..color = _filledColor
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round;

  static final Paint _glowPaint = Paint()
    ..color = _glowColor.withValues(alpha: 0.35)
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round;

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
    _glowPaint.strokeWidth = strokeWidth + 3.0 + (glowSpread > 0 ? 2.0 : 0.0);

    final Rect arcRect = Rect.fromCircle(center: center, radius: radius);

    // Start from the top (-π/2)
    double currentAngle = -pi / 2;

    for (int i = 0; i < segmentCount; i++) {
      final bool isFilled = i < filledCount;

      if (isFilled) {
        // High-performance neon glow: soft outer stroke pass (no CPU MaskFilter blur)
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
        oldDelegate.glowSpread != glowSpread;
  }
}

// ---------------------------------------------------------------------------
// Horizontal Segmented Loading Bar Widget
// ---------------------------------------------------------------------------
class SegmentedLoadingBar extends StatelessWidget {
  const SegmentedLoadingBar({
    super.key,
    required this.progress,
    this.segmentCount = 16,
    this.segmentHeight = 16,
    this.segmentGap = 4,
  });

  /// A value from 0.0 to 1.0 representing the loading progress.
  final double progress;

  /// Number of block segments in the bar.
  final int segmentCount;

  /// Height of each individual segment block.
  final double segmentHeight;

  /// Gap between each segment.
  final double segmentGap;

  // ── Colours ──
  static const Color _glowColor = Color(0xFF5C5CDB); // outer glow
  static const Color _borderColor = Color(0xFF2A2A5E); // inner border
  static const Color _trackColor = Color(0xFF1A1A30); // empty track bg
  static const Color _segmentEmpty = Color(0xFF2B2D42); // unfilled segment
  static const Color _segmentFilled = Color(0xFF5C6BC0); // filled segment
  static const Color _segmentBorder = Color(0xFF3A3A6A); // segment outline

  @override
  Widget build(BuildContext context) {
    final int filledCount = (progress * segmentCount).ceil().clamp(
      0,
      segmentCount,
    );

    return Container(
      // Outer glow
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(6),
        boxShadow: [
          BoxShadow(
            color: _glowColor.withValues(alpha: 0.55),
            blurRadius: 16,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Container(
        // Outer border
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: _glowColor,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: _glowColor, width: 2),
        ),
        child: Container(
          // Inner dark border
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            color: _borderColor,
            borderRadius: BorderRadius.circular(3),
          ),
          child: Container(
            // Track background
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: _trackColor,
              borderRadius: BorderRadius.circular(2),
            ),
            child: Row(
              children: List.generate(segmentCount, (index) {
                final bool isFilled = index < filledCount;
                return Expanded(
                  child: Container(
                    height: segmentHeight,
                    margin: EdgeInsets.only(
                      right: index < segmentCount - 1 ? segmentGap : 0,
                    ),
                    decoration: BoxDecoration(
                      color: isFilled ? _segmentFilled : _segmentEmpty,
                      borderRadius: BorderRadius.circular(2),
                      border: Border.all(
                        color: isFilled
                            ? _segmentFilled.withValues(alpha: 0.8)
                            : _segmentBorder,
                        width: 1,
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
        ),
      ),
    );
  }
}
