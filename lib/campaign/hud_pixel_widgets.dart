import 'package:flutter/material.dart';
import 'package:nettrace_development/widget/game_pressable.dart';

/// Shared palette constants for campaign HUD widgets.
class HudPalette {
  const HudPalette._();

  static const Color bgDark = Color(0xEB0B1220);
  static const Color bgCard = Color(0xF0111B2E);
  static const Color bgSlot = Color(0xFF17243B);
  static const Color bgSlotMuted = Color(0xFF0F182B);
  static const Color borderSlate = Color(0xFF3B4D6B);
  static const Color borderDim = Color(0xFF233047);
  static const Color cyan = Color(0xFF38BDF8);
  static const Color amber = Color(0xFFFBBF24);
  static const Color green = Color(0xFF34D399);
  static const Color blue = Color(0xFF60A5FA);
  static const Color textPrimary = Color(0xFFF8FAFC);
  static const Color textMuted = Color(0xFF94A3B8);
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

/// Stepped pixel-bevel panel with drop shadow, top rim highlight, and optional accent bar.
class PixelHudPanel extends StatelessWidget {
  const PixelHudPanel({
    super.key,
    required this.child,
    this.fillColor = HudPalette.bgDark,
    this.borderColor = HudPalette.borderSlate,
    this.notchSize = 3,
    this.borderWidth = 1.5,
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
      painter: _PixelBevelPainter(
        fillColor: fillColor,
        borderColor: borderColor,
        notchSize: notchSize,
        borderWidth: borderWidth,
        accentColor: accentColor,
        glowColor: glowColor,
      ),
      child: Padding(
        padding: padding,
        child: child,
      ),
    );
  }
}

class _PixelBevelPainter extends CustomPainter {
  const _PixelBevelPainter({
    required this.fillColor,
    required this.borderColor,
    required this.notchSize,
    required this.borderWidth,
    this.accentColor,
    this.glowColor,
  });

  final Color fillColor;
  final Color borderColor;
  final double notchSize;
  final double borderWidth;
  final Color? accentColor;
  final Color? glowColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 8 || size.height <= 8) return;

    final double bw = borderWidth;
    final double radius = (notchSize * 2.5).clamp(8.0, 16.0);
    final Rect rect = Rect.fromLTWH(
      bw / 2,
      bw / 2,
      size.width - bw,
      size.height - bw,
    );
    final RRect frameRRect = RRect.fromRectAndRadius(
      rect,
      Radius.circular(radius),
    );

    if (glowColor != null) {
      canvas.drawRRect(
        frameRRect,
        Paint()
          ..color = glowColor!
          ..maskFilter = const MaskFilter.blur(BlurStyle.outer, 8),
      );
    }

    // Soft ambient drop shadow
    canvas.drawRRect(
      frameRRect.shift(const Offset(0, 4)),
      Paint()
        ..color = const Color(0x55000000)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
    );

    canvas.drawRRect(
      frameRRect,
      Paint()
        ..color = fillColor
        ..style = PaintingStyle.fill,
    );

    // Subtle top sheen
    if (size.width > (radius + bw) * 2) {
      canvas.drawLine(
        Offset(radius + bw, bw + 0.5),
        Offset(size.width - radius - bw, bw + 0.5),
        Paint()
          ..color = const Color(0x26FFFFFF)
          ..strokeWidth = 1.0,
      );
    }

    if (accentColor != null && size.height > 20) {
      final double barTop = (radius * 0.65).clamp(6.0, 14.0);
      final double barHeight = size.height - barTop * 2;
      if (barHeight > 4) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(bw + 4, barTop, 3.5, barHeight),
            const Radius.circular(2),
          ),
          Paint()..color = accentColor!,
        );
      }
    }

    canvas.drawRRect(
      frameRRect,
      Paint()
        ..color = borderColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = bw,
    );
  }

  @override
  bool shouldRepaint(covariant _PixelBevelPainter oldDelegate) {
    return oldDelegate.fillColor != fillColor ||
        oldDelegate.borderColor != borderColor ||
        oldDelegate.notchSize != notchSize ||
        oldDelegate.borderWidth != borderWidth ||
        oldDelegate.accentColor != accentColor ||
        oldDelegate.glowColor != glowColor;
  }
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
      child: CustomPaint(
        painter: _PixelMatrixPainter(
          rows: _matrixFor(kind),
          color: color,
        ),
      ),
    );
  }

  static List<String> _matrixFor(PixelIconKind kind) {
    switch (kind) {
      case PixelIconKind.wrench:
        return const [
          '......###...',
          '.....##.##..',
          '.....##..##.',
          '.....#####..',
          '....#####...',
          '...####.....',
          '..####......',
          '.####.......',
          '###o#.......',
          '#o##........',
          '###.........',
          '............',
        ];
      case PixelIconKind.kitBag:
        return const [
          '....####....',
          '...##..##...',
          '.##########.',
          '############',
          '##oo####oo##',
          '############',
          '###oooooo###',
          '############',
          '############',
          '.##########.',
          '............',
          '............',
        ];
      case PixelIconKind.notebook:
        return const [
          '..########..',
          '.##########.',
          '.#o########.',
          '.##.######..',
          '.#o########.',
          '.##.######..',
          '.#o########.',
          '.##.######..',
          '.#o########.',
          '.##########.',
          '..########..',
          '............',
        ];
      case PixelIconKind.menu:
        return const [
          '............',
          '.##########.',
          '.##########.',
          '............',
          '.##########.',
          '.##########.',
          '............',
          '.##########.',
          '.##########.',
          '............',
          '............',
          '............',
        ];
      case PixelIconKind.exitDoor:
        return const [
          '.######.....',
          '.#oooo#.....',
          '.#oooo#..##.',
          '.#oooo#.####',
          '.#o##o######',
          '.#oooo#.####',
          '.#oooo#..##.',
          '.#oooo#.....',
          '.#oooo#.....',
          '.######.....',
          '............',
          '............',
        ];
      case PixelIconKind.chat:
        return const [
          '.##########.',
          '############',
          '##ooo##ooo##',
          '############',
          '##oooooooo##',
          '############',
          '.##########.',
          '..####......',
          '..###.......',
          '..#.........',
          '............',
          '............',
        ];
      case PixelIconKind.rack:
        return const [
          '..########..',
          '..#oo##oo#..',
          '..########..',
          '..#oooooo#..',
          '..########..',
          '..#oo##oo#..',
          '..########..',
          '..#oooooo#..',
          '..########..',
          '..#oo##oo#..',
          '..########..',
          '............',
        ];
      case PixelIconKind.monitor:
        return const [
          '.##########.',
          '############',
          '##oooooooo##',
          '##oooooooo##',
          '##oooooooo##',
          '############',
          '.##########.',
          '....####....',
          '...######...',
          '..########..',
          '............',
          '............',
        ];
      case PixelIconKind.chevronUp:
        return const [
          '............',
          '............',
          '.....##.....',
          '....####....',
          '...######...',
          '..###..###..',
          '.###....###.',
          '..#......#..',
          '............',
          '............',
          '............',
          '............',
        ];
      case PixelIconKind.chevronDown:
        return const [
          '............',
          '............',
          '............',
          '..#......#..',
          '.###....###.',
          '..###..###..',
          '...######...',
          '....####....',
          '.....##.....',
          '............',
          '............',
          '............',
        ];
      case PixelIconKind.waypointArrow:
        return const [
          '.....##.....',
          '....####....',
          '...######...',
          '..########..',
          '.##########.',
          '.####oo####.',
          '..##....##..',
          '.....##.....',
          '.....##.....',
          '.....##.....',
          '............',
          '............',
        ];
      case PixelIconKind.check:
        return const [
          '............',
          '.........##.',
          '........###.',
          '.......###..',
          '..#...###...',
          '.###.###....',
          '..#####.....',
          '...###......',
          '....#.......',
          '............',
          '............',
          '............',
        ];
      case PixelIconKind.cableStraight:
        return const [
          '..###..###..',
          '..#o#..#o#..',
          '..###..###..',
          '...#....#...',
          '...#....#...',
          '...######...',
          '.....##.....',
          '.....##.....',
          '.....##.....',
          '....####....',
          '............',
          '............',
        ];
      case PixelIconKind.cableCross:
        return const [
          '.###....###.',
          '.#o#....#o#.',
          '..##....##..',
          '...##..##...',
          '....####....',
          '.....##.....',
          '....####....',
          '...##..##...',
          '..##....##..',
          '.###....###.',
          '............',
          '............',
        ];
      case PixelIconKind.cableConsole:
        return const [
          '.##########.',
          '############',
          '##oo####oo##',
          '##o##oo#####',
          '##oo###oo###',
          '############',
          '.##########.',
          '.....##.....',
          '.....##.....',
          '....####....',
          '............',
          '............',
        ];
      case PixelIconKind.router:
        return const [
          '...#....#...',
          '...#....#...',
          '...#....#...',
          '.##########.',
          '############',
          '##o#o##o#o##',
          '############',
          '.##########.',
          '..##....##..',
          '............',
          '............',
          '............',
        ];
      case PixelIconKind.info:
        return const [
          '...######...',
          '..########..',
          '.####oo####.',
          '.##########.',
          '.####oo####.',
          '.####oo####.',
          '.####oo####.',
          '.####oo####.',
          '..########..',
          '...######...',
          '............',
          '............',
        ];
    }
  }
}

class _PixelMatrixPainter extends CustomPainter {
  const _PixelMatrixPainter({
    required this.rows,
    required this.color,
  });

  final List<String> rows;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final double cellW = size.width / 12.0;
    final double cellH = size.height / 12.0;
    final Paint primaryPaint = Paint()
      ..color = color
      ..isAntiAlias = false;
    final Paint detailPaint = Paint()
      ..color = color.withValues(alpha: 0.42)
      ..isAntiAlias = false;

    for (int r = 0; r < rows.length && r < 12; r++) {
      final String row = rows[r];
      for (int c = 0; c < row.length && c < 12; c++) {
        final String ch = row[c];
        if (ch == '.') continue;
        canvas.drawRect(
          Rect.fromLTWH(c * cellW, r * cellH, cellW + 0.25, cellH + 0.25),
          ch == 'o' ? detailPaint : primaryPaint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _PixelMatrixPainter oldDelegate) {
    return oldDelegate.color != color || oldDelegate.rows != rows;
  }
}

/// Square 38x38 pixel-beveled icon button with optional corner count badge.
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
            fillColor: active ? const Color(0xF017253D) : HudPalette.bgDark,
            borderColor: active ? HudPalette.cyan : HudPalette.borderSlate,
            glowColor: active ? const Color(0x4438E8FF) : null,
            notchSize: 3,
            borderWidth: 1.5,
            child: SizedBox(
              width: 38,
              height: 38,
              child: Center(
                child: PixelHudIcon(
                  kind: icon,
                  color: iconColor,
                  size: 18,
                ),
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
                  color: const Color(0xFF0D1526),
                  border: Border.all(
                    color: active ? HudPalette.cyan : HudPalette.amber,
                    width: 1,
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
