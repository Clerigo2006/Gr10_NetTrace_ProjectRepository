import 'package:flutter/material.dart';

/// Single source of truth for NetTrace UI colors.
///
/// Navy base, cyan for network and link state, gold for actions and
/// objectives. Green and red are reserved for link up/down and pass/fail.
class NetTraceColors {
  const NetTraceColors._();

  static const Color bg = Color(0xFF070D18);
  static const Color bgDeep = Color(0xFF0B1220);
  static const Color panel = Color(0xFF111B2E);
  static const Color slot = Color(0xFF17243B);
  static const Color slotMuted = Color(0xFF0F182B);
  static const Color border = Color(0xFF3B4D6B);
  static const Color borderDim = Color(0xFF233047);

  static const Color cyan = Color(0xFF38BDF8);
  static const Color blue = Color(0xFF60A5FA);
  static const Color gold = Color(0xFFF3A833);
  static const Color goldBright = Color(0xFFFBBF24);
  static const Color goldDark = Color(0xFFB45309);
  static const Color green = Color(0xFF34D399);
  static const Color red = Color(0xFFF87171);

  static const Color text = Color(0xFFF8FAFC);
  static const Color textMuted = Color(0xFF94A3B8);
}

/// Shared text styles. All UI labels use the Silkscreen pixel font.
class NetTraceText {
  const NetTraceText._();

  static TextStyle pixel({
    double size = 12,
    Color color = NetTraceColors.text,
    double letterSpacing = 0.6,
    FontWeight weight = FontWeight.w700,
  }) {
    return TextStyle(
      fontFamily: 'Silkscreen',
      color: color,
      fontSize: size,
      fontWeight: weight,
      letterSpacing: letterSpacing,
      height: 1.0,
    );
  }
}
