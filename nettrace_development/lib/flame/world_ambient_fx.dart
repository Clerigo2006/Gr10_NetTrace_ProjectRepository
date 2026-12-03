import 'dart:math' as math;
import 'dart:ui';
import 'package:flame/components.dart';
import 'package:flame/game.dart';
import 'package:flutter/painting.dart' show TextPainter, TextSpan, TextStyle;
import 'package:nettrace_development/flame/iso_map_component.dart';
import 'package:nettrace_development/state/app_state.dart';

class _CampusLeaf {
  _CampusLeaf({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.phase,
    required this.isGold,
  });

  double x;
  double y;
  final double vx;
  final double vy;
  final double phase;
  final bool isGold;
}

/// Renders ambient coastal breeze leaves, fountain ripples, warm streetlamp
/// pulses, blinking rack LEDs (fault red/amber vs repaired green/cyan), and
/// workstation monitor glow over visible map props.
class IsoMapAmbientOverlayComponent extends PositionComponent
    with HasGameReference<FlameGame> {
  IsoMapAmbientOverlayComponent({
    required this.mapRef,
    required this.isCampus,
    required this.isRoomOnline,
  }) : super(priority: 99992) {
    if (isCampus) {
      for (int i = 0; i < 14; i++) {
        _leaves.add(
          _CampusLeaf(
            x: (i * 127 % 1280) - 640.0,
            y: (i * 79 % 680) - 340.0,
            vx: -26.0 - (i % 4) * 6.5,
            vy: 12.0 + (i % 3) * 4.5,
            phase: i * 0.9,
            isGold: i % 4 == 0,
          ),
        );
      }
    }
  }

  final IsoMapComponent mapRef;
  final bool isCampus;
  final bool Function() isRoomOnline;

  final List<_CampusLeaf> _leaves = <_CampusLeaf>[];
  double _time = 0.0;

  static const Set<String> _ledPropNames = {
    'rack',
    'server',
    'router_stand',
    'noc_wall',
    'router',
    'switch',
    'firewall',
    'patch',
  };

  @override
  void update(double dt) {
    super.update(dt);
    final step = dt.clamp(0.0, 0.05);
    _time += NetTraceAppState.instance.backgroundMotion ? step : step * 0.35;
    if (!isCampus || !NetTraceAppState.instance.backgroundMotion) return;

    for (final leaf in _leaves) {
      leaf.x += leaf.vx * step;
      leaf.y += (leaf.vy + math.sin(_time * 2.3 + leaf.phase) * 9.0) * step;
      if (leaf.x < -640.0) leaf.x += 1280.0;
      if (leaf.y > 340.0) leaf.y -= 680.0;
    }
  }

  @override
  void render(Canvas canvas) {
    if (!mapRef.isLoadedMap) return;

    final view = mapRef.visibleWorldRect(margin: 140.0);
    final bool motion = NetTraceAppState.instance.backgroundMotion;
    final bool online = isRoomOnline();

    for (final obj in mapRef.objects) {
      final bounds = obj.worldBounds;
      if (!view.overlaps(bounds)) continue;

      switch (obj.name) {
        case 'fountain':
          if (motion) _drawFountainFx(canvas, bounds);
          break;
        case 'lamp':
          if (motion) _drawLampGlow(canvas, bounds, obj.phase);
          break;
        case 'pcdesk':
        case 'triage_desk':
          _drawPcMonitorGlow(canvas, bounds, obj.phase, online);
          break;
        default:
          if (_ledPropNames.contains(obj.name)) {
            _drawHardwareLeds(canvas, bounds, obj.phase, online);
          }
          break;
      }
    }

    if (isCampus && motion) {
      final cam = game.camera.viewfinder.position;
      for (final leaf in _leaves) {
        final wx = cam.x + leaf.x;
        final wy = cam.y + leaf.y;
        final flutter = math.sin(_time * 4.2 + leaf.phase) * 1.4;
        canvas.drawRect(
          Rect.fromLTWH(wx, wy + flutter, 3.0, 2.0),
          Paint()
            ..color = leaf.isGold
                ? const Color(0xB8FBBF24)
                : const Color(0xB84ADE80),
        );
      }
    }
  }

  void _drawFountainFx(Canvas canvas, Rect b) {
    final cx = b.left + b.width * 0.5;
    final cy = b.top + b.height * 0.52;
    for (int i = 0; i < 2; i++) {
      final p = ((_time * 0.85) + i * 0.5) % 1.0;
      final rx = b.width * (0.16 + p * 0.24);
      final ry = b.height * (0.07 + p * 0.11);
      final alpha = ((1.0 - p) * 0.55).clamp(0.0, 1.0);
      canvas.drawOval(
        Rect.fromCenter(center: Offset(cx, cy), width: rx * 2, height: ry * 2),
        Paint()
          ..color = Color.fromRGBO(56, 232, 255, alpha)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4,
      );
    }

    final dropPaint = Paint()..color = const Color(0xCCBAE6FD);
    for (int d = 0; d < 6; d++) {
      final phase = (_time * 1.9 + d * 0.166) % 1.0;
      final angle = -math.pi * 0.8 + (d / 5.0) * math.pi * 0.6;
      final dx = math.cos(angle) * phase * 11.0;
      final arcY = -math.sin(phase * math.pi) * 13.0;
      canvas.drawRect(
        Rect.fromLTWH(cx + dx - 1.0, (b.top + b.height * 0.34) + arcY, 2.2, 2.2),
        dropPaint,
      );
    }
  }

  void _drawLampGlow(Canvas canvas, Rect b, double phase) {
    final pulse = 0.5 + 0.5 * math.sin(_time * 2.6 + phase);
    final center = Offset(b.left + b.width * 0.5, b.top + b.height * 0.22);
    canvas.drawCircle(
      center,
      14.0 + pulse * 4.0,
      Paint()..color = Color.fromRGBO(251, 191, 36, 0.10 + pulse * 0.10),
    );
    canvas.drawCircle(
      center,
      4.5,
      Paint()..color = Color.fromRGBO(254, 240, 138, 0.35 + pulse * 0.25),
    );
  }

  void _drawPcMonitorGlow(Canvas canvas, Rect b, double phase, bool online) {
    final pulse = 0.5 + 0.5 * math.sin(_time * 4.0 + phase);
    final rect = Rect.fromLTWH(
      b.left + b.width * 0.37,
      b.top + b.height * 0.27,
      b.width * 0.26,
      b.height * 0.14,
    );
    final color = online
        ? Color.fromRGBO(56, 232, 255, 0.10 + pulse * 0.09)
        : Color.fromRGBO(245, 158, 11, 0.06 + pulse * 0.05);
    canvas.drawRect(rect, Paint()..color = color);
  }

  void _drawHardwareLeds(Canvas canvas, Rect b, double phase, bool online) {
    final y = b.top + b.height * 0.34;
    final startX = b.left + b.width * 0.36;
    final spacing = (b.width * 0.28) / 3.0;

    for (int i = 0; i < 4; i++) {
      final tick = ((_time * (2.6 + i * 0.55) + phase + i * 0.7) % 1.0);
      final lit = online ? (i == 0 || tick > 0.28) : (tick > 0.45);
      if (!lit) continue;
      final Color c = online
          ? (i.isEven ? const Color(0xFF22C55E) : const Color(0xFF38E8FF))
          : (i.isEven ? const Color(0xFFEF4444) : const Color(0xFFF59E0B));
      canvas.drawRect(
        Rect.fromLTWH(startX + i * spacing, y + (i % 2) * 4.0, 2.5, 2.5),
        Paint()..color = c,
      );
    }
  }
}

/// One-shot sparkle burst, scan sweep, and rising label rendered over interacted props.
class InteractionBurstEffectComponent extends PositionComponent {
  InteractionBurstEffectComponent({
    required Vector2 position,
    required this.primaryColor,
    required this.secondaryColor,
    this.showScanRing = false,
    this.floatingLabel,
  }) : super(position: position, priority: 99996);

  final Color primaryColor;
  final Color secondaryColor;
  final bool showScanRing;
  final String? floatingLabel;

  static const double _durationSec = 0.68;
  double _elapsed = 0.0;
  TextPainter? _tp;

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    if (floatingLabel != null && floatingLabel!.isNotEmpty) {
      _tp = TextPainter(
        text: TextSpan(
          text: floatingLabel,
          style: TextStyle(
            fontFamily: 'Silkscreen',
            color: primaryColor,
            fontSize: 8.5,
            fontWeight: FontWeight.w700,
            backgroundColor: const Color(0xD9090E1A),
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
    }
  }

  @override
  void update(double dt) {
    super.update(dt);
    _elapsed += dt.clamp(0.0, 0.05);
    if (_elapsed >= _durationSec) {
      removeFromParent();
    }
  }

  @override
  void render(Canvas canvas) {
    final p = (_elapsed / _durationSec).clamp(0.0, 1.0);
    final ease = 1.0 - math.pow(1.0 - p, 2);
    final alpha = (1.0 - p).clamp(0.0, 1.0);

    if (showScanRing) {
      final radius = 8.0 + ease * 26.0;
      canvas.drawOval(
        Rect.fromCenter(center: Offset.zero, width: radius * 2, height: radius),
        Paint()
          ..color = primaryColor.withValues(alpha: alpha * 0.78)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0,
      );
    }

    const int count = 10;
    for (int i = 0; i < count; i++) {
      final angle = (i / count) * math.pi * 2.0 + 0.25;
      final dist = 5.0 + ease * (18.0 + (i % 3) * 5.0);
      final sx = math.cos(angle) * dist;
      final sy = math.sin(angle) * dist * 0.65 - ease * 10.0;
      final color = i.isEven ? primaryColor : secondaryColor;
      canvas.drawRect(
        Rect.fromLTWH(sx - 1.5, sy - 1.5, 3.0, 3.0),
        Paint()..color = color.withValues(alpha: alpha),
      );
    }

    if (_tp != null) {
      final rise = -16.0 - ease * 20.0;
      _tp!.paint(canvas, Offset(-_tp!.width * 0.5, rise));
    }
  }
}

/// Subtle footstep dust puff spawned behind walking feet outdoors.
class FootstepDustComponent extends PositionComponent {
  FootstepDustComponent({required Vector2 position})
      : super(position: position, priority: 4);

  static const double _durationSec = 0.36;
  double _elapsed = 0.0;

  @override
  void update(double dt) {
    super.update(dt);
    _elapsed += dt.clamp(0.0, 0.05);
    if (_elapsed >= _durationSec) {
      removeFromParent();
    }
  }

  @override
  void render(Canvas canvas) {
    final p = (_elapsed / _durationSec).clamp(0.0, 1.0);
    final alpha = (1.0 - p) * 0.45;
    final spread = p * 5.0;
    final r = 2.2 + p * 1.8;
    final paint = Paint()..color = Color.fromRGBO(203, 213, 225, alpha);
    canvas.drawCircle(Offset(-spread - 1.5, -p * 3.0), r, paint);
    canvas.drawCircle(Offset(spread + 1.5, -p * 2.0), r * 0.85, paint);
  }
}
