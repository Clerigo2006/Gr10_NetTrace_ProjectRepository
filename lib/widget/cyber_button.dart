import 'package:flutter/material.dart';
import 'package:nettrace_development/widget/game_pressable.dart';

enum PixelButtonVariant { standard, primary, secondary }

/// Stepped pixel-corner button built to match NetTrace sprite buttons
/// (`#141C2E` navy, `#546082` slate border, `#F3A833` gold active border).
class CyberButton extends StatelessWidget {
  const CyberButton({
    super.key,
    required this.label,
    this.onTap,
    this.badgeText,
    this.width = 300,
    this.height = 44,
    this.variant = PixelButtonVariant.standard,
    this.showChevron = true,
  });

  final String label;
  final VoidCallback? onTap;
  final String? badgeText;
  final double? width;
  final double height;
  final PixelButtonVariant variant;
  final bool showChevron;

  static const Color _navyFill = Color(0xFF121B2E);
  static const Color _slateBorder = Color(0xFF3E4E6E);
  static const Color _goldBorder = Color(0xFFF59E0B);
  static const Color _goldPressedFill = Color(0xFFF59E0B);
  static const Color _goldPressedBorder = Color(0xFFB45309);
  static const Color _cyanNode = Color(0xFF38BDF8);

  @override
  Widget build(BuildContext context) {
    final bool isEnabled = onTap != null;
    return Semantics(
      button: true,
      enabled: isEnabled,
      label: label,
      child: GamePressable.builder(
        onTap: onTap,
        builder: (hovered, pressed) => Opacity(
          opacity: isEnabled ? 1 : 0.45,
          child: _buildFace(hovered: hovered, pressed: pressed),
        ),
      ),
    );
  }

  Widget _buildFace({required bool hovered, required bool pressed}) {
    final bool activeHighlight =
        hovered || variant == PixelButtonVariant.primary;

    Color fillColor;
    Color borderColor;
    Color textColor;

    if (pressed) {
      fillColor = _goldPressedFill;
      borderColor = _goldPressedBorder;
      textColor = _navyFill;
    } else if (variant == PixelButtonVariant.secondary) {
      fillColor = hovered ? _navyFill : const Color(0xFF0E1422);
      borderColor = hovered ? _goldBorder : _slateBorder;
      textColor = hovered ? Colors.white : const Color(0xFFCBD5E1);
    } else {
      fillColor = _navyFill;
      borderColor = activeHighlight ? _goldBorder : _slateBorder;
      textColor = Colors.white;
    }

    return CustomPaint(
      painter: PixelChamferPainter(
        fillColor: fillColor,
        borderColor: borderColor,
        notchSize: 4,
        borderWidth: 2,
      ),
      child: SizedBox(
        width: width,
        height: height,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              if (badgeText != null)
                _buildBadge(
                  badgeText!,
                  active: activeHighlight,
                  pressed: pressed,
                )
              else
                _buildPixelIndicator(active: activeHighlight, pressed: pressed),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'Silkscreen',
                    color: textColor,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.6,
                  ),
                ),
              ),
              if (showChevron && (activeHighlight || pressed))
                Text(
                  '>',
                  style: TextStyle(
                    fontFamily: 'Silkscreen',
                    color: textColor,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBadge(
    String text, {
    required bool active,
    required bool pressed,
  }) {
    final Color fg = pressed
        ? _navyFill
        : (active ? _cyanNode : const Color(0xFFCBD5E1));
    final Color border = pressed ? _navyFill : _slateBorder;

    return Container(
      width: 22,
      height: 22,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: pressed ? Colors.transparent : const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: border, width: 1.4),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontFamily: 'Silkscreen',
          color: fg,
          fontSize: 11,
          fontWeight: FontWeight.w700,
          height: 1.0,
        ),
      ),
    );
  }

  Widget _buildPixelIndicator({required bool active, required bool pressed}) {
    return Container(
      width: 9,
      height: 9,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: pressed
            ? _navyFill
            : (active ? _cyanNode : const Color(0xFF334155)),
        border: Border.all(
          color: pressed
              ? _navyFill
              : (active ? const Color(0xFF7DD3FC) : _slateBorder),
          width: 1.2,
        ),
      ),
    );
  }
}

/// Shared painter for smooth modern rounded panels with soft shadow and sheen.
class PixelChamferPainter extends CustomPainter {
  const PixelChamferPainter({
    required this.fillColor,
    required this.borderColor,
    this.notchSize = 4,
    this.borderWidth = 2,
  });

  final Color fillColor;
  final Color borderColor;
  final double notchSize;
  final double borderWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final double radius = notchSize >= 4 ? 14.0 : (notchSize >= 3 ? 10.0 : 7.0);
    final double inset = borderWidth / 2;
    final RRect rrect = RRect.fromRectAndRadius(
      Rect.fromLTWH(
        inset,
        inset,
        (size.width - borderWidth).clamp(0.0, size.width),
        (size.height - borderWidth).clamp(0.0, size.height),
      ),
      Radius.circular(radius),
    );

    canvas.drawRRect(
      rrect.shift(const Offset(0, 3)),
      Paint()
        ..color = const Color(0x55000000)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    );

    canvas.drawRRect(
      rrect,
      Paint()
        ..color = fillColor
        ..style = PaintingStyle.fill,
    );

    canvas.drawRRect(
      rrect,
      Paint()
        ..color = borderColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = borderWidth,
    );

    if (size.width > radius * 2 + 8) {
      canvas.drawLine(
        Offset(radius, inset + 1.0),
        Offset(size.width - radius, inset + 1.0),
        Paint()
          ..color = const Color(0x1EFFFFFF)
          ..strokeWidth = 1.0,
      );
    }
  }

  @override
  bool shouldRepaint(covariant PixelChamferPainter oldDelegate) {
    return oldDelegate.fillColor != fillColor ||
        oldDelegate.borderColor != borderColor ||
        oldDelegate.notchSize != notchSize ||
        oldDelegate.borderWidth != borderWidth;
  }
}
