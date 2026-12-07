import 'dart:math';

import 'package:flutter/material.dart';
import 'package:nettrace_development/campaign/hud_pixel_widgets.dart';

class VirtualThumbstick extends StatefulWidget {
  const VirtualThumbstick({super.key, required this.onDirectionChanged});

  final ValueChanged<Offset> onDirectionChanged;

  @override
  State<VirtualThumbstick> createState() => _VirtualThumbstickState();
}

class _VirtualThumbstickState extends State<VirtualThumbstick> {
  int? _pointer;
  Offset _knobOffset = Offset.zero;
  static const double _radius = 39.0;

  void _updateStick(Offset localPos) {
    const center = Offset(_radius, _radius);
    final delta = localPos - center;
    final dist = delta.distance;
    if (dist < 5) {
      setState(() => _knobOffset = Offset.zero);
      widget.onDirectionChanged(Offset.zero);
      return;
    }
    final clampedDist = min(dist, _radius - 15);
    final norm = delta / dist;
    setState(() => _knobOffset = norm * clampedDist);
    widget.onDirectionChanged(norm * ((clampedDist - 5) / (_radius - 20)));
  }

  void _resetStick(PointerEvent event) {
    if (_pointer != event.pointer) return;
    _pointer = null;
    setState(() => _knobOffset = Offset.zero);
    widget.onDirectionChanged(Offset.zero);
  }

  @override
  Widget build(BuildContext context) {
    final active = _knobOffset != Offset.zero;
    return Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: (event) {
        if (_pointer != null) return;
        _pointer = event.pointer;
        _updateStick(event.localPosition);
      },
      onPointerMove: (event) {
        if (_pointer == event.pointer) _updateStick(event.localPosition);
      },
      onPointerUp: _resetStick,
      onPointerCancel: _resetStick,
      child: SizedBox(
        width: _radius * 2,
        height: _radius * 2,
        child: Stack(
          alignment: Alignment.center,
          children: [
            CustomPaint(
              size: const Size(_radius * 2, _radius * 2),
              painter: _ThumbstickBasePainter(knobOffset: _knobOffset),
            ),
            Transform.translate(
              offset: _knobOffset,
              child: Container(
                width: 28,
                height: 28,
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
                    width: 7,
                    height: 7,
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
      ),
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
