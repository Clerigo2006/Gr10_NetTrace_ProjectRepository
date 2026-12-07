import 'package:flutter/material.dart';

/// Hardware faceplate palette: graphite, steel and one amber accent.
class NetColors {
  const NetColors._();

  static const night = Color(0xFF121416);
  static const panel = Color(0xFF1C1F22);
  static const slot = Color(0xFF262A2E);
  static const frame = Color(0xFF5B6168);
  static const cyan = Color(0xFFE3A64A); // Active state uses the accent.
  static const amber = Color(0xFFE3A64A);
  static const linkUp = Color(0xFF5FD07A);
  static const fault = Color(0xFFE5716B);
  static const text = Color(0xFFE8E6DC);
  static const muted = Color(0xFFA3A8AD);
}

/// Square-edged frame with small notched corners.
class PixelBorder extends OutlinedBorder {
  const PixelBorder({
    super.side = const BorderSide(color: NetColors.frame),
    this.notch = 2,
  });

  final double notch;

  Path _path(Rect r) {
    final n = notch;
    return Path()
      ..addPolygon([
        Offset(r.left + n, r.top),
        Offset(r.right - n, r.top),
        Offset(r.right, r.top + n),
        Offset(r.right, r.bottom - n),
        Offset(r.right - n, r.bottom),
        Offset(r.left + n, r.bottom),
        Offset(r.left, r.bottom - n),
        Offset(r.left, r.top + n),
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
        borderSide: BorderSide(color: color),
      );

  return ThemeData(
    brightness: Brightness.dark,
    scaffoldBackgroundColor: Colors.black,
    pageTransitionsTheme: transitions,
    colorScheme: const ColorScheme.dark(
      primary: NetColors.amber,
      secondary: NetColors.amber,
      surface: NetColors.panel,
      error: NetColors.fault,
    ),
    dialogTheme: const DialogThemeData(
      backgroundColor: NetColors.panel,
      shape: PixelBorder(),
    ),
    filledButtonTheme: const FilledButtonThemeData(style: button),
    elevatedButtonTheme: const ElevatedButtonThemeData(style: button),
    outlinedButtonTheme: const OutlinedButtonThemeData(style: button),
    textButtonTheme: const TextButtonThemeData(style: button),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: NetColors.slot,
      enabledBorder: field(NetColors.frame),
      focusedBorder: field(NetColors.amber),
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
