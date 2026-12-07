import 'package:flutter/material.dart';
import 'package:nettrace_development/theme/nettrace_theme.dart';
import 'package:nettrace_development/widget/game_pressable.dart';
import 'package:nettrace_development/widget/pixel_frame.dart';

enum PixelButtonVariant { standard, primary, secondary }

/// Pixel-corner button. Navy fill, slate border, gold active border.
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
  static const Color _secondaryFill = Color(0xFF0E1422);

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
      fillColor = NetTraceColors.gold;
      borderColor = NetTraceColors.goldDark;
      textColor = _navyFill;
    } else if (variant == PixelButtonVariant.secondary) {
      fillColor = hovered ? _navyFill : _secondaryFill;
      borderColor = hovered ? NetTraceColors.gold : NetTraceColors.border;
      textColor = hovered ? Colors.white : const Color(0xFFCBD5E1);
    } else {
      fillColor = _navyFill;
      borderColor = activeHighlight ? NetTraceColors.gold : NetTraceColors.border;
      textColor = Colors.white;
    }

    return SizedBox(
      width: width,
      height: height,
      child: PixelFrame(
        fillColor: fillColor,
        borderColor: borderColor,
        notchSize: 4,
        borderWidth: 2,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          children: [
            if (badgeText != null)
              _buildBadge(badgeText!, active: activeHighlight, pressed: pressed)
            else
              _buildIndicator(active: activeHighlight, pressed: pressed),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: NetTraceText.pixel(size: 12, color: textColor),
              ),
            ),
            if (showChevron && (activeHighlight || pressed))
              Text('>', style: NetTraceText.pixel(size: 14, color: textColor)),
          ],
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
        : (active ? NetTraceColors.cyan : const Color(0xFFCBD5E1));
    return Container(
      width: 22,
      height: 22,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: pressed ? Colors.transparent : const Color(0xFF1E293B),
        border: Border.all(
          color: pressed ? _navyFill : NetTraceColors.border,
          width: 1.5,
        ),
      ),
      child: Text(text, style: NetTraceText.pixel(size: 11, color: fg)),
    );
  }

  Widget _buildIndicator({required bool active, required bool pressed}) {
    return Container(
      width: 9,
      height: 9,
      color: pressed
          ? _navyFill
          : (active ? NetTraceColors.cyan : const Color(0xFF334155)),
    );
  }
}

/// Kept for existing callers. Now draws the shared pixel-corner frame.
class PixelChamferPainter extends PixelFramePainter {
  const PixelChamferPainter({
    required super.fillColor,
    required super.borderColor,
    super.notchSize = 4,
    super.borderWidth = 2,
  });
}
