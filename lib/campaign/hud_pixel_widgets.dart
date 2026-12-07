import 'package:flutter/material.dart';
import 'package:nettrace_development/theme/nettrace_theme.dart';
import 'package:nettrace_development/widget/game_pressable.dart';

/// Shared palette constants for campaign HUD widgets.
class HudPalette {
  const HudPalette._();

  static const Color bgDark = Color(0xEB1B2140);
  static const Color bgCard = Color(0xF01B2140);
  static const Color bgSlot = NetColors.slot;
  static const Color bgSlotMuted = Color(0xFF141932);
  static const Color borderSlate = NetColors.frame;
  static const Color borderDim = Color(0xFF3D3A6B);
  static const Color cyan = NetColors.cyan;
  static const Color amber = NetColors.amber;
  static const Color green = NetColors.linkUp;
  static const Color blue = Color(0xFF60A5FA);
  static const Color textPrimary = NetColors.text;
  static const Color textMuted = NetColors.muted;
}

class CampaignInstructionText extends StatelessWidget {
  const CampaignInstructionText(
    this.text, {
    super.key,
    required this.style,
    this.targets = const [],
    this.accent = HudPalette.blue,
  });

  final String text;
  final TextStyle style;
  final Iterable<String> targets;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final lower = text.toLowerCase();
    final terms = targets
        .map((target) => target.toLowerCase())
        .where((target) => target.isNotEmpty && lower.contains(target))
        .toSet()
        .toList()
      ..sort((a, b) => b.length.compareTo(a.length));
    final marked = r'`([^`]+)`';
    final pattern = RegExp(
      terms.isEmpty ? marked : '$marked|\\b(?:${terms.map(RegExp.escape).join('|')})\\b',
      caseSensitive: false,
    );
    final highlights = <TextSpan>[];
    var offset = 0;
    for (final match in pattern.allMatches(text)) {
      if (offset < match.start) {
        highlights.add(TextSpan(text: text.substring(offset, match.start)));
      }
      highlights.add(TextSpan(
        text: match[1] ?? match[0],
        style: TextStyle(color: accent, fontWeight: FontWeight.w700),
      ));
      offset = match.end;
    }
    if (highlights.isEmpty) return Text(text, style: style);
    if (offset < text.length) highlights.add(TextSpan(text: text.substring(offset)));
    return Text.rich(TextSpan(children: highlights), style: style);
  }
}

/// Notched pixel panel with a hard drop shadow and optional accent bar.
class PixelHudPanel extends StatelessWidget {
  const PixelHudPanel({
    super.key,
    required this.child,
    this.fillColor = HudPalette.bgDark,
    this.borderColor = HudPalette.borderSlate,
    this.notchSize = 3,
    this.borderWidth = 2,
    this.accentColor,
    this.glowColor,
    this.padding = EdgeInsets.zero,
  });

  final Widget child;
  final Color fillColor;
  final Color borderColor;
  final double notchSize;
  final double borderWidth;
  final Color? accentColor;
  final Color? glowColor;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _PixelPanelPainter(this),
      child: Padding(padding: padding, child: child),
    );
  }
}

class _PixelPanelPainter extends CustomPainter {
  const _PixelPanelPainter(this.panel);

  final PixelHudPanel panel;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 8 || size.height <= 8) return;

    final shape = PixelBorder(notch: panel.notchSize);
    final bw = panel.borderWidth;
    final rect = Offset.zero & size;
    final outline = shape.getOuterPath(rect.deflate(bw / 2));
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..isAntiAlias = false;

    canvas.drawPath(
      outline.shift(const Offset(3, 3)),
      Paint()..color = const Color(0x80000000),
    );
    if (panel.glowColor != null) {
      canvas.drawPath(
        shape.getOuterPath(rect.inflate(2)),
        stroke
          ..color = panel.glowColor!
          ..strokeWidth = 3,
      );
    }
    canvas.drawPath(outline, Paint()..color = panel.fillColor);

    // Top highlight, like a lit bezel.
    canvas.drawRect(
      Rect.fromLTWH(panel.notchSize + bw, bw, size.width - (panel.notchSize + bw) * 2, 2),
      Paint()..color = const Color(0x26FFFFFF),
    );

    // Accent shown as a column of port LEDs.
    if (panel.accentColor != null && size.height > 20) {
      final led = Paint()..color = panel.accentColor!;
      for (var y = 8.0; y + 4 <= size.height - 8; y += 7) {
        canvas.drawRect(Rect.fromLTWH(bw + 3, y, 4, 4), led);
      }
    }

    canvas.drawPath(
      outline,
      stroke
        ..color = panel.borderColor
        ..strokeWidth = bw,
    );
  }

  @override
  bool shouldRepaint(covariant _PixelPanelPainter old) =>
      old.panel.fillColor != panel.fillColor ||
      old.panel.borderColor != panel.borderColor ||
      old.panel.notchSize != panel.notchSize ||
      old.panel.borderWidth != panel.borderWidth ||
      old.panel.accentColor != panel.accentColor ||
      old.panel.glowColor != panel.glowColor;
}

/// Pixel-art icon variants rendered on a 12x12 integer grid.
enum PixelIconKind {
  wrench,
  kitBag,
  notebook,
  menu,
  exitDoor,
  chat,
  rack,
  monitor,
  chevronUp,
  chevronDown,
  waypointArrow,
  check,
  cableStraight,
  cableCross,
  cableConsole,
  router,
  info,
}

/// Crisp 12x12 integer-grid pixel icon without anti-alias blur.
class PixelHudIcon extends StatelessWidget {
  const PixelHudIcon({
    super.key,
    required this.kind,
    required this.color,
    this.size = 16,
  });

  final PixelIconKind kind;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _PixelMatrixPainter(_matrixFor(kind), color)),
    );
  }

  // Rows are separated by spaces. Empty trailing rows are omitted.
  static String _matrixFor(PixelIconKind kind) => switch (kind) {
        PixelIconKind.wrench => '......###... .....##.##.. .....##..##. .....#####.. ....#####... ...####..... ..####...... .####....... ###o#....... #o##........ ###.........',
        PixelIconKind.kitBag => '....####.... ...##..##... .##########. ############ ##oo####oo## ############ ###oooooo### ############ ############ .##########.',
        PixelIconKind.notebook => '..########.. .##########. .#o########. .##.######.. .#o########. .##.######.. .#o########. .##.######.. .#o########. .##########. ..########..',
        PixelIconKind.menu => '............ .##########. .##########. ............ .##########. .##########. ............ .##########. .##########.',
        PixelIconKind.exitDoor => '.######..... .#oooo#..... .#oooo#..##. .#oooo#.#### .#o##o###### .#oooo#.#### .#oooo#..##. .#oooo#..... .#oooo#..... .######.....',
        PixelIconKind.chat => '.##########. ############ ##ooo##ooo## ############ ##oooooooo## ############ .##########. ..####...... ..###....... ..#.........',
        PixelIconKind.rack => '..########.. ..#oo##oo#.. ..########.. ..#oooooo#.. ..########.. ..#oo##oo#.. ..########.. ..#oooooo#.. ..########.. ..#oo##oo#.. ..########..',
        PixelIconKind.monitor => '.##########. ############ ##oooooooo## ##oooooooo## ##oooooooo## ############ .##########. ....####.... ...######... ..########..',
        PixelIconKind.chevronUp => '............ ............ .....##..... ....####.... ...######... ..###..###.. .###....###. ..#......#..',
        PixelIconKind.chevronDown => '............ ............ ............ ..#......#.. .###....###. ..###..###.. ...######... ....####.... .....##.....',
        PixelIconKind.waypointArrow => '.....##..... ....####.... ...######... ..########.. .##########. .####oo####. ..##....##.. .....##..... .....##..... .....##.....',
        PixelIconKind.check => '............ .........##. ........###. .......###.. ..#...###... .###.###.... ..#####..... ...###...... ....#.......',
        PixelIconKind.cableStraight => '..###..###.. ..#o#..#o#.. ..###..###.. ...#....#... ...#....#... ...######... .....##..... .....##..... .....##..... ....####....',
        PixelIconKind.cableCross => '.###....###. .#o#....#o#. ..##....##.. ...##..##... ....####.... .....##..... ....####.... ...##..##... ..##....##.. .###....###.',
        PixelIconKind.cableConsole => '.##########. ############ ##oo####oo## ##o##oo##### ##oo###oo### ############ .##########. .....##..... .....##..... ....####....',
        PixelIconKind.router => '...#....#... ...#....#... ...#....#... .##########. ############ ##o#o##o#o## ############ .##########. ..##....##..',
        PixelIconKind.info => '...######... ..########.. .####oo####. .##########. .####oo####. .####oo####. .####oo####. .####oo####. ..########.. ...######...',
      };
}

class _PixelMatrixPainter extends CustomPainter {
  const _PixelMatrixPainter(this.matrix, this.color);

  final String matrix;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final cellW = size.width / 12.0;
    final cellH = size.height / 12.0;
    final primary = Paint()
      ..color = color
      ..isAntiAlias = false;
    final detail = Paint()
      ..color = color.withValues(alpha: 0.42)
      ..isAntiAlias = false;
    final rows = matrix.split(' ');

    for (var r = 0; r < rows.length && r < 12; r++) {
      for (var c = 0; c < rows[r].length && c < 12; c++) {
        final ch = rows[r][c];
        if (ch == '.') continue;
        canvas.drawRect(
          Rect.fromLTWH(c * cellW, r * cellH, cellW + 0.25, cellH + 0.25),
          ch == 'o' ? detail : primary,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _PixelMatrixPainter old) =>
      old.color != color || old.matrix != matrix;
}

/// Square 38x38 pixel icon button with optional corner count badge.
class PixelIconSquareButton extends StatelessWidget {
  const PixelIconSquareButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.iconColor = HudPalette.cyan,
    this.active = false,
    this.badge,
    this.tooltip,
  });

  final PixelIconKind icon;
  final VoidCallback onTap;
  final Color iconColor;
  final bool active;
  final String? badge;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final Widget button = GamePressable(
      onTap: onTap,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          PixelHudPanel(
            fillColor: active ? HudPalette.bgSlot : HudPalette.bgDark,
            borderColor: active ? HudPalette.cyan : HudPalette.borderSlate,
            glowColor: active ? const Color(0x554FD8F5) : null,
            child: SizedBox(
              width: 38,
              height: 38,
              child: Center(
                child: PixelHudIcon(kind: icon, color: iconColor, size: 18),
              ),
            ),
          ),
          if (badge != null)
            Positioned(
              right: -3,
              bottom: -3,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                decoration: BoxDecoration(
                  color: NetColors.night,
                  border: Border.all(
                    color: active ? HudPalette.cyan : HudPalette.amber,
                  ),
                ),
                child: Text(
                  badge!,
                  style: const TextStyle(
                    fontFamily: 'Silkscreen',
                    color: HudPalette.amber,
                    fontSize: 7,
                    fontWeight: FontWeight.w700,
                    height: 1.0,
                  ),
                ),
              ),
            ),
        ],
      ),
    );

    if (tooltip != null) {
      return Tooltip(message: tooltip!, child: button);
    }
    return button;
  }
}

class NetworkStatusMessage extends StatelessWidget {
  const NetworkStatusMessage(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: Text(
        message,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          color: HudPalette.textPrimary,
          fontSize: 12,
          height: 1.2,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}
