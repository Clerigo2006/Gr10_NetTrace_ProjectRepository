import 'package:flutter/material.dart';

enum PixelButtonVariant {
  standard,
  primary,
  secondary,
}

/// Stepped pixel-corner button built to match NetTrace sprite buttons
/// (`#141C2E` navy, `#546082` slate border, `#F3A833` gold active border).
class CyberButton extends StatefulWidget {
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

  @override
  State<CyberButton> createState() => _CyberButtonState();
}

class _CyberButtonState extends State<CyberButton> {
  bool _isHovered = false;
  bool _isPressed = false;

  static const Color _navyFill = Color(0xFF121B2E);
  static const Color _slateBorder = Color(0xFF3E4E6E);
  static const Color _goldBorder = Color(0xFFF59E0B);
  static const Color _goldPressedFill = Color(0xFFF59E0B);
  static const Color _goldPressedBorder = Color(0xFFB45309);
  static const Color _cyanNode = Color(0xFF38BDF8);

  @override
  Widget build(BuildContext context) {
    final bool isEnabled = widget.onTap != null;
    final bool activeHighlight =
        _isHovered || widget.variant == PixelButtonVariant.primary;

    Color fillColor;
    Color borderColor;
    Color textColor;

    if (_isPressed && isEnabled) {
      fillColor = _goldPressedFill;
      borderColor = _goldPressedBorder;
      textColor = _navyFill;
    } else if (widget.variant == PixelButtonVariant.secondary) {
      fillColor = _isHovered ? _navyFill : const Color(0xFF0E1422);
      borderColor = _isHovered ? _goldBorder : _slateBorder;
      textColor = _isHovered ? Colors.white : const Color(0xFFCBD5E1);
    } else {
      fillColor = _navyFill;
      borderColor = activeHighlight ? _goldBorder : _slateBorder;
      textColor = Colors.white;
    }

    final double targetScale = isEnabled
        ? (_isPressed ? 0.97 : (_isHovered ? 1.02 : 1.0))
        : 1.0;

    return Semantics(
      button: true,
      enabled: isEnabled,
      label: widget.label,
      child: MouseRegion(
        cursor: isEnabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
        onEnter: isEnabled ? (_) => setState(() => _isHovered = true) : null,
        onExit: isEnabled
            ? (_) => setState(() {
                  _isHovered = false;
                  _isPressed = false;
                })
            : null,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: isEnabled ? (_) => setState(() => _isPressed = true) : null,
          onTapUp: isEnabled ? (_) => setState(() => _isPressed = false) : null,
          onTapCancel:
              isEnabled ? () => setState(() => _isPressed = false) : null,
          onTap: widget.onTap,
          child: Opacity(
            opacity: isEnabled ? 1.0 : 0.45,
            child: AnimatedScale(
              scale: targetScale,
              duration: const Duration(milliseconds: 90),
              curve: Curves.easeOut,
              child: CustomPaint(
                painter: PixelChamferPainter(
                  fillColor: fillColor,
                  borderColor: borderColor,
                  notchSize: 4,
                  borderWidth: 2,
                ),
                child: SizedBox(
                  width: widget.width,
                  height: widget.height,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      children: [
                        if (widget.badgeText != null)
                          _buildBadge(
                            widget.badgeText!,
                            active: activeHighlight,
                            pressed: _isPressed,
                          )
                        else
                          _buildPixelIndicator(
                            active: activeHighlight,
                            pressed: _isPressed,
                          ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            widget.label,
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
                        if (widget.showChevron &&
                            (activeHighlight || _isPressed))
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
              ),
            ),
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
