import 'package:flutter/material.dart';

/// NetTrace palette, drawn from the logo and wordmark.
class NetColors {
  const NetColors._();

  static const night = Color(0xFF070D18);
  static const panel = Color(0xFF1B2140);
  static const slot = Color(0xFF252C52);
  static const frame = Color(0xFF7C74C9);
  static const cyan = Color(0xFF4FD8F5);
  static const amber = Color(0xFFFFB02E);
  static const linkUp = Color(0xFF4ADE80);
  static const fault = Color(0xFFF87171);
  static const text = Color(0xFFF8FAFC);
  static const muted = Color(0xFFA5ADCB);
}

/// Hard-edged frame with notched corners.
class PixelBorder extends OutlinedBorder {
  const PixelBorder({
    super.side = const BorderSide(color: NetColors.frame, width: 2),
    this.notch = 4,
  });

  final double notch;

  Path _path(Rect r) {
    final n = notch;
    return Path()
      ..addPolygon([
        Offset(r.left + n, r.top),
        Offset(r.right - n, r.top),
        Offset(r.right - n, r.top + n),
        Offset(r.right, r.top + n),
        Offset(r.right, r.bottom - n),
        Offset(r.right - n, r.bottom - n),
        Offset(r.right - n, r.bottom),
        Offset(r.left + n, r.bottom),
        Offset(r.left + n, r.bottom - n),
        Offset(r.left, r.bottom - n),
        Offset(r.left, r.top + n),
        Offset(r.left + n, r.top + n),
      ], true);
  }

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) => _path(rect);

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      _path(rect.deflate(side.width));

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    if (side.style == BorderStyle.none) return;
    canvas.drawPath(_path(rect.deflate(side.width / 2)), side.toPaint());
  }

  @override
  PixelBorder copyWith({BorderSide? side}) =>
      PixelBorder(side: side ?? this.side, notch: notch);

  @override
  ShapeBorder scale(double t) =>
      PixelBorder(side: side.scale(t), notch: notch * t);
}

ThemeData netTraceTheme({required PageTransitionsTheme transitions}) {
  const label = TextStyle(fontFamily: 'Silkscreen', fontSize: 11);
  const button = ButtonStyle(
    shape: WidgetStatePropertyAll(PixelBorder()),
    textStyle: WidgetStatePropertyAll(label),
    minimumSize: WidgetStatePropertyAll(Size(64, 44)),
  );
  OutlineInputBorder field(Color color) => OutlineInputBorder(
        borderRadius: BorderRadius.zero,
        borderSide: BorderSide(color: color, width: 2),
      );

  return ThemeData(
    brightness: Brightness.dark,
    scaffoldBackgroundColor: Colors.black,
    pageTransitionsTheme: transitions,
    colorScheme: const ColorScheme.dark(
      primary: NetColors.amber,
      secondary: NetColors.cyan,
      surface: NetColors.panel,
      error: NetColors.fault,
    ),
    dialogTheme: const DialogThemeData(
      backgroundColor: NetColors.panel,
      shape: PixelBorder(notch: 6),
    ),
    filledButtonTheme: const FilledButtonThemeData(style: button),
    elevatedButtonTheme: const ElevatedButtonThemeData(style: button),
    outlinedButtonTheme: const OutlinedButtonThemeData(style: button),
    textButtonTheme: const TextButtonThemeData(style: button),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: NetColors.slot,
      enabledBorder: field(NetColors.frame),
      focusedBorder: field(NetColors.cyan),
    ),
    tooltipTheme: const TooltipThemeData(
      decoration: ShapeDecoration(color: NetColors.slot, shape: PixelBorder()),
      textStyle: label,
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: NetColors.panel,
      contentTextStyle: label.copyWith(color: NetColors.text),
      shape: const PixelBorder(),
      behavior: SnackBarBehavior.floating,
    ),
  );
}
