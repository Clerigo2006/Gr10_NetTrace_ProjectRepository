import 'dart:math';

import 'package:flutter/material.dart';
import 'package:nettrace_development/campaign/hud_pixel_widgets.dart';

class VirtualThumbstick extends StatefulWidget {
  const VirtualThumbstick({
    super.key,
    required this.onDirectionChanged,
    this.floating = false,
    this.leftHanded = false,
    this.scale = 1.0,
    this.restingMargin = 14.0,
  });

  final ValueChanged<Offset> onDirectionChanged;

  /// When true, fills the surrounding movement zone and repositions the
  /// thumbstick base center to each finger-down position (MLBB-style),
  /// returning to the default resting corner on release.
  final bool floating;
  final bool leftHanded;
  final double scale;
  final double restingMargin;

  @override
  State<VirtualThumbstick> createState() => _VirtualThumbstickState();
}

class _VirtualThumbstickState extends State<VirtualThumbstick> {
  int? _pointer;
  Offset? _anchorCenter;
  Offset _knobOffset = Offset.zero;
  static const double _radius = 39.0;

  double get _scaledRadius => _radius * (widget.floating ? widget.scale : 1.0);

  Offset _clampCenter(Offset raw, Size areaSize) {
    final r = _scaledRadius;
    final minX = min(r, areaSize.width / 2);
    final maxX = max(minX, areaSize.width - r);
    final minY = min(r, areaSize.height / 2);
    final maxY = max(minY, areaSize.height - r);
    return Offset(
      raw.dx.clamp(minX, maxX).toDouble(),
      raw.dy.clamp(minY, maxY).toDouble(),
    );
  }

  Offset _restingCenter(Size areaSize) {
    final r = _scaledRadius;
    final pad = widget.restingMargin + r;
    final x = widget.leftHanded ? areaSize.width - pad : pad;
    final y = areaSize.height - pad;
    return _clampCenter(Offset(x, y), areaSize);
  }

  void _updateStick(Offset localPos, Offset center) {
    final scaleFactor = widget.floating ? widget.scale : 1.0;
    final outerR = _radius * scaleFactor;
    final deadzone = 5.0 * scaleFactor;
    final maxTravel = max(1.0, (_radius - 15.0) * scaleFactor);
    final delta = localPos - center;
    final dist = delta.distance;
    if (dist < deadzone) {
      setState(() => _knobOffset = Offset.zero);
      widget.onDirectionChanged(Offset.zero);
      return;
    }
    final clampedDist = min(dist, maxTravel);
    final norm = delta / dist;
    setState(() => _knobOffset = norm * clampedDist);
    final travelSpan = max(1.0, outerR - (20.0 * scaleFactor));
    final normalizedMag = ((clampedDist - deadzone) / travelSpan).clamp(
      0.0,
      1.0,
    );
    widget.onDirectionChanged(norm * normalizedMag);
  }

  void _resetStick(PointerEvent event) {
    if (_pointer != event.pointer) return;
    _pointer = null;
    _anchorCenter = null;
    setState(() => _knobOffset = Offset.zero);
    widget.onDirectionChanged(Offset.zero);
  }

  Widget _buildStickVisual({required double scaleFactor}) {
    final active = _knobOffset != Offset.zero || _pointer != null;
    final diameter = _radius * 2 * scaleFactor;
    final knobSize = 28.0 * scaleFactor;
    final dotSize = 7.0 * scaleFactor;

    return SizedBox(
      width: diameter,
      height: diameter,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: Size(diameter, diameter),
            painter: _ThumbstickBasePainter(knobOffset: _knobOffset),
          ),
          Transform.translate(
            offset: _knobOffset,
            child: Container(
              width: knobSize,
              height: knobSize,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: active
                    ? const Color(0xEB101B2E)
                    : const Color(0xCC0B1220),
                border: Border.all(
                  color: active ? HudPalette.amber : HudPalette.cyan,
                  width: 1.8,
                ),
                boxShadow: [
                  BoxShadow(
                    color: active
                        ? const Color(0x66F3A833)
                        : const Color(0x4438E8FF),
                    blurRadius: 8,
                  ),
                ],
              ),
              child: Center(
                child: Container(
                  width: dotSize,
                  height: dotSize,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: active ? HudPalette.amber : HudPalette.cyan,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.floating) {
      const center = Offset(_radius, _radius);
      return Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: (event) {
          if (_pointer != null) return;
          _pointer = event.pointer;
          _updateStick(event.localPosition, center);
        },
        onPointerMove: (event) {
          if (_pointer == event.pointer) {
            _updateStick(event.localPosition, center);
          }
        },
        onPointerUp: _resetStick,
        onPointerCancel: _resetStick,
        child: _buildStickVisual(scaleFactor: 1.0),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final areaSize = constraints.biggest;
        final resting = _restingCenter(areaSize);
        final activeCenter = _anchorCenter ?? resting;
        final r = _scaledRadius;
        final isActive = _pointer != null;

        return Listener(
          behavior: HitTestBehavior.translucent,
          onPointerDown: (event) {
            if (_pointer != null) return;
            final center = _clampCenter(event.localPosition, areaSize);
            setState(() {
              _pointer = event.pointer;
              _anchorCenter = center;
              _knobOffset = Offset.zero;
            });
            widget.onDirectionChanged(Offset.zero);
          },
          onPointerMove: (event) {
            if (_pointer != event.pointer) return;
            final center = _anchorCenter ?? resting;
            _updateStick(event.localPosition, center);
          },
          onPointerUp: _resetStick,
          onPointerCancel: _resetStick,
          child: SizedBox.expand(
            child: Stack(
              children: [
                AnimatedPositioned(
                  duration: isActive
                      ? Duration.zero
                      : const Duration(milliseconds: 140),
                  curve: Curves.easeOutCubic,
                  left: activeCenter.dx - r,
                  top: activeCenter.dy - r,
                  child: IgnorePointer(
                    child: Opacity(
                      opacity: isActive ? 1.0 : 0.72,
                      child: _buildStickVisual(scaleFactor: widget.scale),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ThumbstickBasePainter extends CustomPainter {
  const _ThumbstickBasePainter({required this.knobOffset});

  final Offset knobOffset;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final outerR = size.width / 2 - 2;
    final active = knobOffset != Offset.zero;

    canvas.drawCircle(center, outerR, Paint()..color = const Color(0x440B1220));
    canvas.drawCircle(
      center,
      outerR,
      Paint()
        ..color = const Color(0x990B1220)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );
    canvas.drawCircle(
      center,
      outerR - 1.5,
      Paint()
        ..color = active ? HudPalette.cyan : const Color(0x8838E8FF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );

    final pipPaint = Paint()
      ..color = active ? HudPalette.cyan : const Color(0xAA94A3B8);
    const double pipR = 1.8;
    canvas.drawCircle(
      Offset(center.dx, center.dy - outerR + 7),
      pipR,
      pipPaint,
    );
    canvas.drawCircle(
      Offset(center.dx, center.dy + outerR - 7),
      pipR,
      pipPaint,
    );
    canvas.drawCircle(
      Offset(center.dx - outerR + 7, center.dy),
      pipR,
      pipPaint,
    );
    canvas.drawCircle(
      Offset(center.dx + outerR - 7, center.dy),
      pipR,
      pipPaint,
    );

    if (active) {
      final angle = atan2(knobOffset.dy, knobOffset.dx);
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: outerR - 1.5),
        angle - 0.45,
        0.90,
        false,
        Paint()
          ..color = HudPalette.amber
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.6,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _ThumbstickBasePainter oldDelegate) =>
      oldDelegate.knobOffset != knobOffset;
}
