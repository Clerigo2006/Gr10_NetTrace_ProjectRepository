import 'package:flutter/material.dart';
import 'package:nettrace_development/campaign/hud_pixel_widgets.dart';
import 'package:nettrace_development/theme/nettrace_theme.dart';
import 'package:nettrace_development/widget/game_pressable.dart';
import 'package:nettrace_development/widget/pixel_frame.dart';

/// Code-drawn main menu button. Replaces the sprite PNG buttons.
///
/// Idle: navy panel, slate border. Hover and primary: gold border and cyan
/// icon. Pressed: gold fill. Disabled: dimmed and not tappable.
class PixelMenuButton extends StatelessWidget {
  const PixelMenuButton({
    super.key,
    required this.label,
    required this.icon,
    required this.onTap,
    this.primary = false,
    this.width = 250,
    this.height = 46,
  });

  final String label;
  final PixelIconKind icon;
  final VoidCallback? onTap;
  final bool primary;
  final double width;
  final double height;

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
        hoverScale: 1.02,
        pressScale: 0.97,
        builder: (hovered, pressed) => Opacity(
          opacity: enabled ? 1 : 0.45,
          child: _face(hovered: hovered, pressed: pressed),
        ),
      ),
    );
  }

  Widget _face({required bool hovered, required bool pressed}) {
    final bool active = hovered || primary;
    final Color fill = pressed
        ? NetTraceColors.gold
        : primary
            ? const Color(0xFF1B2540)
            : hovered
                ? NetTraceColors.slot
                : NetTraceColors.panel;
    final Color border = pressed
        ? NetTraceColors.goldDark
        : active
            ? NetTraceColors.gold
            : NetTraceColors.border;
    final Color textColor =
        pressed ? NetTraceColors.bgDeep : NetTraceColors.text;
    final Color iconColor = pressed
        ? NetTraceColors.bgDeep
        : active
            ? NetTraceColors.cyan
            : NetTraceColors.textMuted;

    return SizedBox(
      width: width,
      height: height,
      child: PixelFrame(
        fillColor: fill,
        borderColor: border,
        notchSize: 4,
        borderWidth: 2,
        accentColor: primary && !pressed ? NetTraceColors.cyan : null,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        child: Row(
          children: [
            SizedBox(
              width: 28,
              height: 28,
              child: PixelFrame(
                fillColor:
                    pressed ? const Color(0x33000000) : NetTraceColors.slotMuted,
                borderColor: pressed ? NetTraceColors.goldDark : NetTraceColors.borderDim,
                notchSize: 2,
                borderWidth: 1.5,
                shadow: false,
                child: Center(
                  child: PixelHudIcon(kind: icon, color: iconColor, size: 16),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: NetTraceText.pixel(size: 12, color: textColor),
              ),
            ),
            if (active || pressed)
              Text(
                '>',
                style: NetTraceText.pixel(size: 14, color: textColor),
              ),
          ],
        ),
      ),
    );
  }
}
