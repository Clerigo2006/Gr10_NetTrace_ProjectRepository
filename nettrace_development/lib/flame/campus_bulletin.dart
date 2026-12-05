import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flutter/painting.dart' show TextPainter, TextSpan, TextStyle;

class CampusBulletin extends PositionComponent {
  CampusBulletin({required super.position, required super.priority});

  final _paint = Paint()..isAntiAlias = false;
  final _title = TextPainter(
    text: const TextSpan(
      text: 'CAMPUS BULLETIN',
      style: TextStyle(
        fontFamily: 'Silkscreen',
        fontSize: 7,
        color: Color(0xFFFFE7A3),
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();

  @override
  void render(Canvas canvas) {
    void rect(double x, double y, double width, double height, Color color) {
      canvas.drawRect(
        Rect.fromLTWH(x, y, width, height),
        _paint..color = color,
      );
    }

    canvas.drawOval(
      const Rect.fromLTWH(-46, -6, 94, 14),
      _paint..color = const Color(0x55202429),
    );
    rect(-33, -45, 7, 45, const Color(0xFF463124));
    rect(26, -45, 7, 45, const Color(0xFF463124));
    rect(-32, -38, 2, 34, const Color(0xFF956C48));
    rect(27, -38, 2, 34, const Color(0xFF956C48));
    rect(-44, -67, 88, 52, const Color(0xFF2A2522));
    rect(-42, -65, 84, 47, const Color(0xFF936647));
    rect(-38, -60, 76, 38, const Color(0xFF574031));
    rect(-40, -64, 80, 12, const Color(0xFF172740));
    _title.paint(canvas, Offset(-_title.width / 2, -63));
    const paper = Color(0xFFE6DDC3);
    const ink = Color(0xFF6C7480);
    for (var index = 0; index < 3; index++) {
      final x = -34 + index * 24.0;
      final y = index.isEven ? -48.0 : -44.0;
      rect(x, y, 19, 21, paper);
      rect(x + 8, y + 2, 3, 3, const Color(0xFF3976AA));
      rect(x + 3, y + 8, 13, 1, ink);
      rect(x + 3, y + 12, 13, 1, ink);
      rect(x + 3, y + 16, 9, 1, ink);
    }
  }

  @override
  void onRemove() {
    _title.dispose();
    super.onRemove();
  }
}
