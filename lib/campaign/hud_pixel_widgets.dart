import 'package:flutter/material.dart';
import 'package:nettrace_development/theme/nettrace_theme.dart';
import 'package:nettrace_development/widget/game_pressable.dart';
import 'package:nettrace_development/widget/pixel_frame.dart';

/// Shared palette constants for campaign HUD widgets.
/// Values match [NetTraceColors]; kept under this name for existing callers.
class HudPalette {
  const HudPalette._();

  static const Color bgDark = Color(0xEB0B1220);
  static const Color bgCard = Color(0xF0111B2E);
  static const Color bgSlot = NetTraceColors.slot;
  static const Color bgSlotMuted = NetTraceColors.slotMuted;
  static const Color borderSlate = NetTraceColors.border;
  static const Color borderDim = NetTraceColors.borderDim;
  static const Color cyan = NetTraceColors.cyan;
  static const Color amber = NetTraceColors.goldBright;
  static const Color green = NetTraceColors.green;
  static const Color blue = NetTraceColors.blue;
  static const Color textPrimary = NetTraceColors.text;
  static const Color textMuted = NetTraceColors.textMuted;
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

/// Pixel-corner HUD panel with hard drop shadow, rim highlight and optional
/// accent tabs and glow.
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
    return PixelFrame(
      fillColor: fillColor,
      borderColor: borderColor,
      notchSize: notchSize,
      borderWidth: borderWidth,
      accentColor: accentColor,
      glowColor: glowColor,
      padding: padding,
      child: child,
    );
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
  profile,
  settings,
  play,
  resume,
  folder,
  flask,
  board,
  bell,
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
      case PixelIconKind.profile:
        return const [
          '....####....',
          '...######...',
          '...######...',
          '...######...',
          '....####....',
          '............',
          '..########..',
          '.##########.',
          '############',
          '############',
          '............',
          '............',
        ];
      case PixelIconKind.settings:
        return const [
          '.....##.....',
          '.##.####.##.',
          '.##########.',
          '..###oo###..',
          '#####oo#####',
          '#####oo#####',
          '..###oo###..',
          '.##########.',
          '.##.####.##.',
          '.....##.....',
          '............',
          '............',
        ];
      case PixelIconKind.play:
        return const [
          '............',
          '...##.......',
          '...####.....',
          '...######...',
          '...########.',
          '...#########',
          '...#########',
          '...########.',
          '...######...',
          '...####.....',
          '...##.......',
          '............',
        ];
      case PixelIconKind.resume:
        return const [
          '............',
          '.#...#......',
          '.##..##.....',
          '.###.###....',
          '.####.####..',
          '.#####.#####',
          '.#####.#####',
          '.####.####..',
          '.###.###....',
          '.##..##.....',
          '.#...#......',
          '............',
        ];
      case PixelIconKind.folder:
        return const [
          '............',
          '.####.......',
          '.#####......',
          '.##########.',
          '.#oooooooo#.',
          '.#oooooooo#.',
          '.#oooooooo#.',
          '.#oooooooo#.',
          '.##########.',
          '............',
          '............',
          '............',
        ];
      case PixelIconKind.flask:
        return const [
          '....####....',
          '.....##.....',
          '.....##.....',
          '....####....',
          '...######...',
          '..###oo###..',
          '.####oo####.',
          '.##########.',
          '.##########.',
          '..########..',
          '............',
          '............',
        ];
      case PixelIconKind.board:
        return const [
          '............',
          '.##########.',
          '.#oooooooo#.',
          '.#o####ooo#.',
          '.#oooooooo#.',
          '.#o###oooo#.',
          '.#oooooooo#.',
          '.##########.',
          '.....##.....',
          '....#..#....',
          '...#....#...',
          '............',
        ];
      case PixelIconKind.bell:
        return const [
          '.....##.....',
          '....####....',
          '...######...',
          '...######...',
          '..########..',
          '..########..',
          '.##########.',
          '.##########.',
          '............',
          '.....##.....',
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

/// Square pixel-corner icon button with optional corner count badge.
class PixelIconSquareButton extends StatelessWidget {
  const PixelIconSquareButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.iconColor = HudPalette.cyan,
    this.active = false,
    this.badge,
    this.tooltip,
    this.size = 38,
  });

  final PixelIconKind icon;
  final VoidCallback onTap;
  final Color iconColor;
  final bool active;
  final String? badge;
  final String? tooltip;
  final double size;

  @override
  Widget build(BuildContext context) {
    final Widget button = GamePressable.builder(
      onTap: onTap,
      builder: (hovered, pressed) {
        final bool lit = active || hovered;
        return Stack(
          clipBehavior: Clip.none,
          children: [
            PixelHudPanel(
              fillColor: pressed
                  ? NetTraceColors.gold
                  : (active ? const Color(0xF017253D) : HudPalette.bgDark),
              borderColor: pressed
                  ? NetTraceColors.goldDark
                  : (lit ? NetTraceColors.gold : HudPalette.borderSlate),
              glowColor: active ? const Color(0x4438E8FF) : null,
              notchSize: 3,
              borderWidth: 2,
              child: SizedBox(
                width: size,
                height: size,
                child: Center(
                  child: PixelHudIcon(
                    kind: icon,
                    color: pressed ? NetTraceColors.bgDeep : iconColor,
                    size: size * 0.47,
                  ),
                ),
              ),
            ),
            if (badge != null)
              Positioned(
                right: -3,
                bottom: -3,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                  decoration: BoxDecoration(
                    color: NetTraceColors.bgDeep,
                    border: Border.all(
                      color: active ? HudPalette.cyan : HudPalette.amber,
                      width: 1,
                    ),
                  ),
                  child: Text(
                    badge!,
                    style: NetTraceText.pixel(
                      size: 7,
                      color: HudPalette.amber,
                      letterSpacing: 0,
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );

    final Widget labeled = Semantics(
      button: true,
      label: tooltip,
      excludeSemantics: tooltip != null,
      child: button,
    );
    if (tooltip != null) {
      return Tooltip(message: tooltip!, child: labeled);
    }
    return labeled;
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
