import 'package:flutter/material.dart';
import 'package:nettrace_development/widget/cyber_button.dart';
import 'package:nettrace_development/widget/game_pressable.dart';

/// Color tokens shared by every NetTrace screen, modal, and HUD widget.
///
/// Navy surfaces, slate borders, gold for active states, cyan for values,
/// red for danger.
abstract final class NetTraceColors {
  static const Color backdropTop = Color(0xFF0B1424);
  static const Color backdrop = Color(0xFF070D18);
  static const Color panel = Color(0xFF101726);
  static const Color panelDeep = Color(0xFF0E1422);
  static const Color navy = Color(0xFF141C2E);
  static const Color navyRaised = Color(0xFF1B2744);
  static const Color slate = Color(0xFF546082);
  static const Color slateSoft = Color(0xFF3E4E6E);
  static const Color rule = Color(0xFF2B3550);
  static const Color divider = Color(0xFF1E2C44);
  static const Color gold = Color(0xFFF3A833);
  static const Color goldDeep = Color(0xFFB45309);
  static const Color amberFill = Color(0xFF2A2110);
  static const Color cyan = Color(0xFF38BDF8);
  static const Color cyanSoft = Color(0xFF7DD3FC);
  static const Color muted = Color(0xFF94A3B8);
  static const Color mutedDeep = Color(0xFF64748B);
  static const Color body = Color(0xFFCBD5E1);
  static const Color danger = Color(0xFFF87171);
  static const Color dangerFill = Color(0xFF28121B);
  static const Color success = Color(0xFF22C55E);
  static const Color successFill = Color(0xFF0F2A1C);
}

/// Silkscreen text styles with the sizes the app already uses.
abstract final class NetTraceText {
  static TextStyle label({
    double size = 10,
    Color color = Colors.white,
    FontWeight weight = FontWeight.w700,
    double letterSpacing = 0,
  }) {
    return TextStyle(
      fontFamily: 'Silkscreen',
      color: color,
      fontSize: size,
      fontWeight: weight,
      letterSpacing: letterSpacing,
    );
  }

  static TextStyle heading({double size = 12, Color? color}) {
    return label(
      size: size,
      color: color ?? NetTraceColors.gold,
      letterSpacing: 0.6,
    );
  }

  static const TextStyle caption = TextStyle(
    color: NetTraceColors.muted,
    fontSize: 11,
  );
}

/// Rounded navy panel with a slate border, soft shadow, and top sheen.
class NetTracePanel extends StatelessWidget {
  const NetTracePanel({
    super.key,
    required this.child,
    this.fillColor = NetTraceColors.panel,
    this.borderColor = NetTraceColors.slateSoft,
    this.notchSize = 3,
    this.borderWidth = 2,
    this.padding = EdgeInsets.zero,
  });

  final Widget child;
  final Color fillColor;
  final Color borderColor;
  final double notchSize;
  final double borderWidth;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: PixelChamferPainter(
        fillColor: fillColor,
        borderColor: borderColor,
        notchSize: notchSize,
        borderWidth: borderWidth,
      ),
      child: Padding(padding: padding, child: child),
    );
  }
}

enum NetTraceChipTone { cyan, gold, danger, primary }

/// Small rounded action button that follows the CyberButton color rules.
class NetTraceChip extends StatelessWidget {
  const NetTraceChip({
    super.key,
    required this.label,
    required this.onTap,
    this.tone = NetTraceChipTone.cyan,
  });

  final String label;
  final VoidCallback? onTap;
  final NetTraceChipTone tone;

  Color get _accent => switch (tone) {
    NetTraceChipTone.cyan => NetTraceColors.cyan,
    NetTraceChipTone.gold || NetTraceChipTone.primary => NetTraceColors.gold,
    NetTraceChipTone.danger => NetTraceColors.danger,
  };

  Color get _base => switch (tone) {
    NetTraceChipTone.primary => NetTraceColors.amberFill,
    NetTraceChipTone.danger => NetTraceColors.dangerFill,
    _ => NetTraceColors.navy,
  };

  @override
  Widget build(BuildContext context) {
    final bool enabled = onTap != null;
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      excludeSemantics: true,
      child: GamePressable.builder(
        onTap: onTap,
        builder: (hovered, pressed) {
          final Color fill = pressed
              ? _accent
              : (hovered
                    ? Color.alphaBlend(_accent.withValues(alpha: 0.16), _base)
                    : _base);
          final Color textColor = pressed
              ? NetTraceColors.panel
              : (tone == NetTraceChipTone.primary ? Colors.white : _accent);
          return Opacity(
            opacity: enabled ? 1 : 0.45,
            child: CustomPaint(
              painter: PixelChamferPainter(
                fillColor: fill,
                borderColor: _accent,
                notchSize: 2,
                borderWidth: 1.5,
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 34),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  child: Center(
                    widthFactor: 1,
                    child: Text(
                      label,
                      textAlign: TextAlign.center,
                      style: NetTraceText.label(
                        size: 9,
                        color: textColor,
                        letterSpacing: 0.4,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Rounded ON/OFF switch with a gold knob.
class NetTraceToggle extends StatelessWidget {
  const NetTraceToggle({super.key, required this.value, required this.onTap});

  final bool value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Duration duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 140);

    return Semantics(
      toggled: value,
      child: GamePressable(
        onTap: onTap,
        child: AnimatedContainer(
          duration: duration,
          width: 72,
          height: 30,
          decoration: BoxDecoration(
            color: value ? NetTraceColors.amberFill : NetTraceColors.panelDeep,
            borderRadius: BorderRadius.circular(9),
            border: Border.all(
              color: value ? NetTraceColors.gold : NetTraceColors.slateSoft,
              width: 2,
            ),
          ),
          child: Stack(
            children: [
              Positioned(
                top: 0,
                bottom: 0,
                left: value ? 0 : null,
                right: value ? null : 0,
                width: 40,
                child: Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      value ? 'ON' : 'OFF',
                      style: NetTraceText.label(
                        size: 9,
                        color: value ? Colors.white : NetTraceColors.muted,
                      ),
                    ),
                  ),
                ),
              ),
              AnimatedAlign(
                duration: duration,
                curve: Curves.easeOutCubic,
                alignment: value ? Alignment.centerRight : Alignment.centerLeft,
                child: Container(
                  width: 22,
                  height: 22,
                  margin: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    color: value
                        ? NetTraceColors.gold
                        : NetTraceColors.mutedDeep,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: NetTraceColors.panel, width: 1.5),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// App-wide Material theming so stock widgets (inputs, buttons, dropdowns,
/// radios, tooltips, snack bars) match the NetTrace panels.
abstract final class NetTraceTheme {
  static const BorderRadius _radius = BorderRadius.all(Radius.circular(9));

  static OutlineInputBorder _inputBorder(Color color) => OutlineInputBorder(
    borderRadius: _radius,
    borderSide: BorderSide(color: color, width: 2),
  );

  static ThemeData apply(ThemeData base) {
    const RoundedRectangleBorder shape = RoundedRectangleBorder(
      borderRadius: _radius,
    );
    final TextStyle buttonText = NetTraceText.label(
      size: 10,
      color: Colors.white,
      letterSpacing: 0.4,
    );

    return base.copyWith(
      canvasColor: NetTraceColors.panel,
      dividerColor: NetTraceColors.divider,
      dividerTheme: const DividerThemeData(
        color: NetTraceColors.divider,
        thickness: 1,
        space: 1,
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: NetTraceColors.gold,
        selectionColor: NetTraceColors.gold.withValues(alpha: 0.35),
        selectionHandleColor: NetTraceColors.gold,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: NetTraceColors.panelDeep,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 11,
        ),
        border: _inputBorder(NetTraceColors.slate),
        enabledBorder: _inputBorder(NetTraceColors.slate),
        focusedBorder: _inputBorder(NetTraceColors.gold),
        disabledBorder: _inputBorder(NetTraceColors.slateSoft),
        errorBorder: _inputBorder(NetTraceColors.danger),
        focusedErrorBorder: _inputBorder(NetTraceColors.danger),
        labelStyle: const TextStyle(color: NetTraceColors.muted, fontSize: 12),
        floatingLabelStyle: const TextStyle(
          color: NetTraceColors.gold,
          fontSize: 12,
        ),
        hintStyle: const TextStyle(
          color: NetTraceColors.mutedDeep,
          fontSize: 12,
        ),
        errorStyle: const TextStyle(color: NetTraceColors.danger, fontSize: 11),
        helperStyle: const TextStyle(color: NetTraceColors.muted, fontSize: 11),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: NetTraceColors.gold,
          foregroundColor: NetTraceColors.panel,
          disabledBackgroundColor: NetTraceColors.slateSoft.withValues(
            alpha: 0.45,
          ),
          disabledForegroundColor: NetTraceColors.muted,
          shape: shape,
          minimumSize: const Size(0, 38),
          textStyle: buttonText,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: NetTraceColors.cyan,
          disabledForegroundColor: NetTraceColors.mutedDeep,
          side: const BorderSide(color: NetTraceColors.slate, width: 1.5),
          shape: shape,
          minimumSize: const Size(0, 38),
          textStyle: buttonText,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: NetTraceColors.cyan,
          disabledForegroundColor: NetTraceColors.mutedDeep,
          shape: shape,
          textStyle: buttonText,
        ),
      ),
      radioTheme: RadioThemeData(
        fillColor: WidgetStateProperty.resolveWith<Color?>(
          (states) => states.contains(WidgetState.selected)
              ? NetTraceColors.gold
              : NetTraceColors.muted,
        ),
      ),
      listTileTheme: const ListTileThemeData(
        iconColor: NetTraceColors.cyan,
        textColor: Colors.white,
        shape: shape,
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: NetTraceColors.navy,
          borderRadius: _radius,
          border: Border.all(color: NetTraceColors.slate, width: 1.5),
        ),
        textStyle: NetTraceText.label(size: 9),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: NetTraceColors.navy,
        contentTextStyle: NetTraceText.label(size: 11, weight: FontWeight.w400),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(12)),
          side: BorderSide(color: NetTraceColors.slate, width: 2),
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}
