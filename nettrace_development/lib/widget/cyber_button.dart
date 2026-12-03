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

  static const Color _navyFill = Color(0xFF141C2E);
  static const Color _slateBorder = Color(0xFF546082);
  static const Color _goldBorder = Color(0xFFF3A833);
  static const Color _goldPressedFill = Color(0xFFEEA538);
  static const Color _goldPressedBorder = Color(0xFFA76D1A);
  static const Color _cyanNode = Color(0xFF38E8FF);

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
      width: 20,
      height: 20,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: pressed ? Colors.transparent : const Color(0xFF1E293B),
        border: Border.all(color: border, width: 1.5),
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
    if (pressed) {
      return Container(
        width: 10,
        height: 10,
        color: _navyFill,
      );
    }
    return Container(
      width: 10,
      height: 10,
      decoration: BoxDecoration(
        color: active ? _cyanNode : const Color(0xFF2B3550),
        border: Border.all(
          color: active ? _navyFill : _slateBorder,
          width: 1.5,
        ),
      ),
    );
  }
}

/// Shared painter for 2px stepped pixel-art corners without blur shadows.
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

  Path _buildSteppedPath(Size size, double inset) {
    final double n = notchSize;
    final double l = inset;
    final double t = inset;
    final double r = size.width - inset;
    final double b = size.height - inset;

    return Path()
      ..moveTo(l + n, t)
      ..lineTo(r - n, t)
      ..lineTo(r - n, t + n)
      ..lineTo(r, t + n)
      ..lineTo(r, b - n)
      ..lineTo(r - n, b - n)
      ..lineTo(r - n, b)
      ..lineTo(l + n, b)
      ..lineTo(l + n, b - n)
      ..lineTo(l, b - n)
      ..lineTo(l, t + n)
      ..lineTo(l + n, t + n)
      ..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final Path path = _buildSteppedPath(size, borderWidth / 2);

    final Paint fillPaint = Paint()
      ..color = fillColor
      ..style = PaintingStyle.fill;
    canvas.drawPath(path, fillPaint);

    final Paint borderPaint = Paint()
      ..color = borderColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = borderWidth;
    canvas.drawPath(path, borderPaint);
  }

  @override
  bool shouldRepaint(covariant PixelChamferPainter oldDelegate) {
    return oldDelegate.fillColor != fillColor ||
        oldDelegate.borderColor != borderColor ||
        oldDelegate.notchSize != notchSize ||
        oldDelegate.borderWidth != borderWidth;
  }
}
