import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flame/components.dart';
import 'package:flame/game.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:nettrace_development/flame/iso_map_component.dart';
import 'package:nettrace_development/state/app_state.dart';

/// Immutable frame uniforms consumed by [CampusAtmosphereShaderOverlay].
class CampusLightingUniforms {
  const CampusLightingUniforms({
    this.time = 0.0,
    this.mode = 0.0,
    this.online = 0.0,
    this.dayPhase = 0.0,
    this.camOffset = Offset.zero,
    this.playerUv = const Offset(0.5, 0.5),
  });

  final double time;
  final double mode; // 0.0 = campus, 1.0 = indoor, 2.0 = white room
  final double online; // 0.0 = offline/blackout, 1.0 = repaired/online
  final double dayPhase; // 0 = dawn, 1 = morning, 2 = afternoon, 3 = night
  final Offset camOffset;
  final Offset playerUv;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CampusLightingUniforms &&
          time == other.time &&
          mode == other.mode &&
          online == other.online &&
          dayPhase == other.dayPhase &&
          camOffset == other.camOffset &&
          playerUv == other.playerUv;

  @override
  int get hashCode =>
      Object.hash(time, mode, online, dayPhase, camOffset, playerUv);
}

/// Camera-culled world-space ground shadows (grounded isometric footprint
/// contact + directional sun cast shadows outdoors and floor ambient-occlusion
/// shadows indoors) drawn below objects and actors.
class IsoWorldShadowLayer extends PositionComponent
    with HasGameReference<FlameGame> {
  IsoWorldShadowLayer({
    required this.mapRef,
    required this.isCampus,
  }) : super(priority: 2);

  final IsoMapComponent mapRef;
  final bool isCampus;

  final Paint _outerShadowPaint = Paint()..color = const Color(0x22040814);
  final Paint _castShadowPaint = Paint()..color = const Color(0x46040814);
  final Paint _contactDarkPaint = Paint()..color = const Color(0x70040812);
  final Paint _contactSeamPaint = Paint()
    ..color = const Color(0x52040814)
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeWidth = 2.4;
  final Paint _indoorAoPaint = Paint()..color = const Color(0x4C040812);
  final Path _shadowPath = Path();

  static const Set<String> _indoorAoProps = {
    'rack',
    'server',
    'crac',
    'cabinet',
    'pcdesk',
    'triage_desk',
    'crate',
    'boxstack',
    'cart',
    'router_stand',
    'noc_wall',
    'plant',
    'ups',
    'table',
    'desk',
    'shelf',
    'chair',
  };

  void _drawCastPolygonFromQuad(
    Canvas canvas,
    Offset top,
    Offset right,
    Offset bottom,
    Offset left,
    Offset sunOffset,
    Paint paint, {
    bool includeRightWing = false,
  }) {
    _shadowPath.reset();
    _shadowPath.moveTo(top.dx, top.dy);
    _shadowPath.lineTo(top.dx + sunOffset.dx, top.dy + sunOffset.dy);
    _shadowPath.lineTo(left.dx + sunOffset.dx, left.dy + sunOffset.dy);
    _shadowPath.lineTo(bottom.dx + sunOffset.dx, bottom.dy + sunOffset.dy);
    if (includeRightWing) {
      _shadowPath.lineTo(right.dx + sunOffset.dx, right.dy + sunOffset.dy);
      _shadowPath.lineTo(right.dx, right.dy);
    }
    _shadowPath.lineTo(bottom.dx, bottom.dy);
    _shadowPath.lineTo(left.dx, left.dy);
    _shadowPath.close();
    canvas.drawPath(_shadowPath, paint);
  }

  void _drawGroundQuad(
    Canvas canvas,
    Offset p0,
    Offset p1,
    Offset p2,
    Offset p3,
    Paint paint,
  ) {
    _shadowPath.reset();
    _shadowPath.moveTo(p0.dx, p0.dy);
    _shadowPath.lineTo(p1.dx, p1.dy);
    _shadowPath.lineTo(p2.dx, p2.dy);
    _shadowPath.lineTo(p3.dx, p3.dy);
    _shadowPath.close();
    canvas.drawPath(_shadowPath, paint);
  }

  Offset _toOffset(Vector2 v) => Offset(v.x, v.y);

  @override
  void render(Canvas canvas) {
    if (!mapRef.isLoadedMap) return;

    final Rect view = mapRef.visibleWorldRect(margin: 220.0);
    final bool hq = NetTraceAppState.instance.highQualityShaders;

    for (final obj in mapRef.objects) {
      final Rect b = obj.worldBounds;
      if (!view.overlaps(b)) continue;
      if (obj.fp.length < 4) continue;

      final double x0 = obj.fp[0];
      final double y0 = obj.fp[1];
      final double x1 = obj.fp[2];
      final double y1 = obj.fp[3];
      final double h = obj.sprite.size.y;

      final Offset top = _toOffset(mapRef.gridToWorld(x0, y0));
      final Offset right = _toOffset(mapRef.gridToWorld(x1, y0));
      final Offset bottom = _toOffset(mapRef.gridToWorld(x1, y1));
      final Offset left = _toOffset(mapRef.gridToWorld(x0, y1));

      if (isCampus) {
        if (obj.name.startsWith('building') ||
            obj.name == 'guardhouse' ||
            obj.name == 'canteen' ||
            obj.name == 'bleachers' ||
            obj.name == 'pillar' ||
            obj.name == 'sign') {
          final double castX = obj.name == 'pillar' || obj.name == 'sign'
              ? (h * 0.24).clamp(16.0, 38.0)
              : (h * 0.14).clamp(24.0, 74.0);
          final Offset sun = Offset(-castX, castX * 0.28);
          if (hq) {
            _drawCastPolygonFromQuad(
              canvas,
              top,
              right,
              bottom,
              left,
              Offset(-castX * 1.18, castX * 0.34),
              _outerShadowPaint,
            );
          }
          _drawCastPolygonFromQuad(
            canvas,
            top,
            right,
            bottom,
            left,
            sun,
            _castShadowPaint,
          );
          // Crisp contact seam along front walls anchors buildings directly onto ground
          _shadowPath.reset();
          _shadowPath.moveTo(left.dx, left.dy);
          _shadowPath.lineTo(bottom.dx, bottom.dy);
          _shadowPath.lineTo(right.dx, right.dy);
          canvas.drawPath(_shadowPath, _contactSeamPaint);
        } else if (obj.name == 'shuttle' ||
            obj.name == 'jeepney' ||
            obj.name == 'car') {
          final Offset center = Offset(
            (top.dx + bottom.dx) * 0.5,
            (top.dy + bottom.dy) * 0.5,
          );
          Offset insetCorner(Offset pt) => Offset(
                pt.dx + (center.dx - pt.dx) * 0.08,
                pt.dy + (center.dy - pt.dy) * 0.08,
              );
          final Offset iTop = insetCorner(top);
          final Offset iRight = insetCorner(right);
          final Offset iBottom = insetCorner(bottom);
          final Offset iLeft = insetCorner(left);
          if (hq) {
            _drawCastPolygonFromQuad(
              canvas,
              iTop,
              iRight,
              iBottom,
              iLeft,
              const Offset(-14.0, 4.0),
              _outerShadowPaint,
            );
          }
          _drawGroundQuad(
            canvas,
            iTop,
            iRight,
            iBottom,
            iLeft,
            _contactDarkPaint,
          );
        } else if (obj.name == 'tree' ||
            obj.name == 'lamp' ||
            obj.name == 'flagpole' ||
            obj.name == 'plant') {
          final Offset root = _toOffset(
            mapRef.gridToWorld(obj.centerGx, obj.centerGy),
          );
          final bool isPole = obj.name == 'lamp' || obj.name == 'flagpole';
          final double swayShift = obj.sprite.angle * 16.0;
          final double castX = isPole
              ? (h * 0.32).clamp(24.0, 44.0)
              : (obj.name == 'plant' ? 14.0 : (h * 0.25).clamp(26.0, 46.0));
          final double rootW = isPole ? 13.0 : (obj.name == 'plant' ? 16.0 : 20.0);
          final double rootH = isPole ? 5.5 : 8.5;

          // Cast canopy/pole shadow connecting smoothly from trunk base toward lower-left
          final Offset castTip = Offset(
            root.dx - castX + swayShift,
            root.dy + castX * 0.24,
          );
          final double spreadY = isPole ? 4.0 : 12.0;
          _shadowPath.reset();
          _shadowPath.moveTo(root.dx, root.dy - rootH * 0.45);
          _shadowPath.lineTo(castTip.dx + 4.0, castTip.dy - spreadY * 0.45);
          _shadowPath.lineTo(castTip.dx - 4.0, castTip.dy + spreadY * 0.55);
          _shadowPath.lineTo(root.dx, root.dy + rootH * 0.45);
          _shadowPath.close();
          if (hq) {
            canvas.drawPath(_shadowPath, _outerShadowPaint);
          }
          canvas.drawPath(_shadowPath, _castShadowPaint);
          if (!isPole) {
            canvas.drawOval(
              Rect.fromCenter(
                center: Offset(
                  root.dx - castX * 0.78 + swayShift,
                  root.dy + castX * 0.19,
                ),
                width: (h * 0.28).clamp(22.0, 40.0),
                height: 15.0,
              ),
              _castShadowPaint,
            );
          }
          // Tight grounded root shadow eliminates floating trunk gaps
          canvas.drawOval(
            Rect.fromCenter(center: root, width: rootW, height: rootH),
            _contactDarkPaint,
          );
        } else if (obj.name == 'fence' ||
            obj.name == 'hedge' ||
            obj.name == 'bench' ||
            obj.name == 'planter' ||
            obj.name == 'picnic' ||
            obj.name == 'fountain' ||
            obj.name == 'goal' ||
            obj.name == 'hoop') {
          final double castX = obj.name == 'fountain' ? 12.0 : 16.0;
          final Offset sun = Offset(-castX, castX * 0.28);
          _drawCastPolygonFromQuad(
            canvas,
            top,
            right,
            bottom,
            left,
            sun,
            _castShadowPaint,
            includeRightWing: obj.name == 'fence',
          );
          _shadowPath.reset();
          _shadowPath.moveTo(left.dx, left.dy);
          _shadowPath.lineTo(bottom.dx, bottom.dy);
          _shadowPath.lineTo(right.dx, right.dy);
          canvas.drawPath(_shadowPath, _contactSeamPaint);
        }
      } else if (_indoorAoProps.contains(obj.name)) {
        if (hq) {
          _drawCastPolygonFromQuad(
            canvas,
            top,
            right,
            bottom,
            left,
            const Offset(-10.0, 3.0),
            _outerShadowPaint,
          );
        }
        _drawGroundQuad(canvas, top, right, bottom, left, _indoorAoPaint);
        _shadowPath.reset();
        _shadowPath.moveTo(left.dx, left.dy);
        _shadowPath.lineTo(bottom.dx, bottom.dy);
        _shadowPath.lineTo(right.dx, right.dy);
        canvas.drawPath(_shadowPath, _contactSeamPaint);
      }
    }
  }
}

/// Camera-culled selective additive bloom ([BlendMode.plus]) for streetlamps,
/// fountain caustics, PC monitors, network rack spills, and unlocked doorways.
class IsoWorldBloomLayer extends PositionComponent
    with HasGameReference<FlameGame> {
  IsoWorldBloomLayer({
    required this.mapRef,
    required this.isCampus,
    required this.isRoomOnline,
  }) : super(priority: 99993);

  final IsoMapComponent mapRef;
  final bool isCampus;
  final bool Function() isRoomOnline;

  final Paint _outerGlowPaint = Paint()..blendMode = BlendMode.plus;
  final Paint _innerGlowPaint = Paint()..blendMode = BlendMode.plus;
  double _time = 0.0;

  static const Set<String> _rackBloomProps = {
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
    final double step = dt.clamp(0.0, 0.05);
    _time += NetTraceAppState.instance.backgroundMotion ? step : step * 0.25;
  }

  @override
  void render(Canvas canvas) {
    if (!mapRef.isLoadedMap || !NetTraceAppState.instance.highQualityShaders) {
      return;
    }

    final Rect view = mapRef.visibleWorldRect(margin: 180.0);
    final bool online = isRoomOnline();

    for (final obj in mapRef.objects) {
      final Rect b = obj.worldBounds;
      if (!view.overlaps(b)) continue;

      final double pulse = 0.5 + 0.5 * math.sin(_time * 2.4 + obj.phase);
      if (obj.name == 'lamp') {
        final Offset top = Offset(b.left + b.width * 0.5, b.top + b.height * 0.22);
        _outerGlowPaint.color = Color.fromRGBO(251, 191, 36, 0.14 + pulse * 0.08);
        _innerGlowPaint.color = Color.fromRGBO(254, 240, 138, 0.24 + pulse * 0.10);
        canvas.drawCircle(top, 28.0 + pulse * 6.0, _outerGlowPaint);
        canvas.drawCircle(top, 11.0, _innerGlowPaint);

        // Warm pavement light pool beneath the lamp post
        final Offset pool = Offset(b.left + b.width * 0.5, b.bottom - 2.0);
        _outerGlowPaint.color = Color.fromRGBO(251, 191, 36, 0.10 + pulse * 0.04);
        canvas.drawOval(
          Rect.fromCenter(center: pool, width: 52.0, height: 22.0),
          _outerGlowPaint,
        );
      } else if (obj.name == 'fountain') {
        final Offset center = Offset(b.left + b.width * 0.5, b.top + b.height * 0.52);
        _outerGlowPaint.color = Color.fromRGBO(56, 232, 255, 0.11 + pulse * 0.07);
        canvas.drawOval(
          Rect.fromCenter(
            center: center,
            width: b.width * 0.72,
            height: b.height * 0.32,
          ),
          _outerGlowPaint,
        );
      } else if (obj.name == 'pcdesk' || obj.name == 'triage_desk') {
        final Offset screen = Offset(
          b.left + b.width * 0.5,
          b.top + b.height * 0.36,
        );
        _outerGlowPaint.color = online
            ? Color.fromRGBO(56, 232, 255, 0.14 + pulse * 0.07)
            : Color.fromRGBO(245, 158, 11, 0.09 + pulse * 0.05);
        canvas.drawOval(
          Rect.fromCenter(center: screen, width: 34.0, height: 22.0),
          _outerGlowPaint,
        );
      } else if (!isCampus && _rackBloomProps.contains(obj.name)) {
        final Offset pool = Offset(b.left + b.width * 0.5, b.bottom - 3.0);
        if (online) {
          _outerGlowPaint.color = Color.fromRGBO(34, 197, 94, 0.11 + pulse * 0.06);
          _innerGlowPaint.color = Color.fromRGBO(56, 232, 255, 0.09 + pulse * 0.05);
        } else {
          _outerGlowPaint.color = Color.fromRGBO(239, 68, 68, 0.12 + pulse * 0.06);
          _innerGlowPaint.color = Color.fromRGBO(245, 158, 11, 0.08 + pulse * 0.05);
        }
        canvas.drawOval(
          Rect.fromCenter(center: pool, width: b.width * 0.92, height: 18.0),
          _outerGlowPaint,
        );
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(b.left + b.width * 0.5, b.top + b.height * 0.42),
            width: b.width * 0.52,
            height: 22.0,
          ),
          _innerGlowPaint,
        );
      }
    }

    // Soft threshold beckon glow on visible interactive doorways
    for (final door in mapRef.doors) {
      if (door.toFolder == null) continue;
      final Vector2 dp = mapRef.gridToWorld(door.centerX, door.centerY);
      if (!view.contains(Offset(dp.x, dp.y))) continue;
      final double doorPulse = 0.5 + 0.5 * math.sin(_time * 1.9 + door.centerX);
      _outerGlowPaint.color =
          Color.fromRGBO(243, 168, 51, 0.09 + doorPulse * 0.05);
      canvas.drawOval(
        Rect.fromCenter(center: Offset(dp.x, dp.y), width: 42.0, height: 18.0),
        _outerGlowPaint,
      );
    }
  }
}

/// Single-pass full-screen GLSL post-atmosphere overlay (sun god-rays outdoors,
/// blackout lantern halo + overhead window shafts indoors, soft vignette).
/// Falls back cleanly to a lightweight gradient painter when shaders are still
/// loading or unavailable in headless tests.
class CampusAtmosphereShaderOverlay extends StatefulWidget {
  const CampusAtmosphereShaderOverlay({
    super.key,
    required this.uniformsListenable,
  });

  final ValueListenable<CampusLightingUniforms> uniformsListenable;

  @override
  State<CampusAtmosphereShaderOverlay> createState() =>
      _CampusAtmosphereShaderOverlayState();
}

class _CampusAtmosphereShaderOverlayState
    extends State<CampusAtmosphereShaderOverlay> {
  ui.FragmentProgram? _program;
  late final Listenable _combined;

  @override
  void initState() {
    super.initState();
    _combined = Listenable.merge([
      widget.uniformsListenable,
      NetTraceAppState.instance,
    ]);
    _loadProgram();
  }

  Future<void> _loadProgram() async {
    try {
      final program =
          await ui.FragmentProgram.fromAsset('shaders/campus_atmosphere.frag');
      if (mounted) {
        setState(() => _program = program);
      }
    } catch (_) {
      // Headless tests or fallback renderers gracefully use gradient rays.
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _combined,
      builder: (context, _) {
        if (!NetTraceAppState.instance.highQualityShaders) {
          return const SizedBox.shrink();
        }
        return IgnorePointer(
          child: RepaintBoundary(
            child: CustomPaint(
              painter: _CampusAtmospherePainter(
                program: _program,
                uniforms: widget.uniformsListenable.value,
              ),
              child: const SizedBox.expand(),
            ),
          ),
        );
      },
    );
  }
}

class _CampusAtmospherePainter extends CustomPainter {
  _CampusAtmospherePainter({
    required this.program,
    required this.uniforms,
  });

  final ui.FragmentProgram? program;
  final CampusLightingUniforms uniforms;

  static final Paint _shaderPaint = Paint();
  static final Paint _rayPaint = Paint();
  static final Paint _vigPaint = Paint();

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;

    final ui.FragmentProgram? prog = program;
    if (prog != null) {
      final ui.FragmentShader shader = prog.fragmentShader()
        ..setFloat(0, size.width)
        ..setFloat(1, size.height)
        ..setFloat(2, uniforms.time)
        ..setFloat(3, uniforms.mode)
        ..setFloat(4, uniforms.online)
        ..setFloat(5, uniforms.camOffset.dx)
        ..setFloat(6, uniforms.camOffset.dy)
        ..setFloat(7, uniforms.playerUv.dx)
        ..setFloat(8, uniforms.playerUv.dy);
      _shaderPaint.shader = shader;
      canvas.drawRect(Offset.zero & size, _shaderPaint);
      _paintDaytimeTint(canvas, size);
      return;
    }

    // Lightweight software fallback matching shader mood while loading or headless.
    final Rect full = Offset.zero & size;
    if (uniforms.mode < 0.5) {
      _rayPaint.shader = const LinearGradient(
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
        colors: [
          Color(0x28FFE49E),
          Color(0x0AFFD180),
          Color(0x00000000),
        ],
        stops: [0.0, 0.42, 0.85],
      ).createShader(full);
      canvas.drawRect(full, _rayPaint);
    } else if (uniforms.mode < 1.5 && uniforms.online < 0.5) {
      final Offset center = Offset(
        size.width * uniforms.playerUv.dx,
        size.height * uniforms.playerUv.dy,
      );
      _rayPaint.shader = RadialGradient(
        center: Alignment(
          (center.dx / size.width) * 2.0 - 1.0,
          (center.dy / size.height) * 2.0 - 1.0,
        ),
        radius: 0.78,
        colors: const [
          Color(0x00050914),
          Color(0x4A050914),
        ],
        stops: const [0.22, 1.0],
      ).createShader(full);
      canvas.drawRect(full, _rayPaint);
    }

    _vigPaint.shader = const RadialGradient(
      radius: 1.05,
      colors: [
        Color(0x00040812),
        Color(0x26040812),
      ],
      stops: [0.58, 1.0],
    ).createShader(full);
    canvas.drawRect(full, _vigPaint);
    _paintDaytimeTint(canvas, size);
  }

  void _paintDaytimeTint(Canvas canvas, Size size) {
    if (uniforms.mode >= 1.5) return; // Keep White Room stark and clean.
    final int phase = uniforms.dayPhase.round().clamp(0, 3);
    final Rect full = Offset.zero & size;
    final bool isOutdoor = uniforms.mode < 0.5;
    switch (phase) {
      case 0: // Dawn
        _rayPaint.shader = LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [
            Color(isOutdoor ? 0x36FFD480 : 0x16FFD480),
            const Color(0x00000000),
          ],
        ).createShader(full);
        canvas.drawRect(full, _rayPaint);
        break;
      case 1: // Morning
        _rayPaint.shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(isOutdoor ? 0x2238BDF8 : 0x0C38BDF8),
            const Color(0x00000000),
          ],
        ).createShader(full);
        canvas.drawRect(full, _rayPaint);
        break;
      case 2: // Afternoon: warm amber-coral late sun
        _rayPaint.shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(isOutdoor ? 0x3EFF8A4C : 0x18FF8A4C),
            Color(isOutdoor ? 0x187C2D12 : 0x00000000),
          ],
        ).createShader(full);
        canvas.drawRect(full, _rayPaint);
        break;
      case 3: // Night: deep indigo twilight with cool moonlight edge
        _rayPaint.shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(isOutdoor ? 0x6409102A : 0x2E09102A),
            Color(isOutdoor ? 0x421E1B4B : 0x1A1E1B4B),
          ],
        ).createShader(full);
        canvas.drawRect(full, _rayPaint);
        break;
    }
  }

  @override
  bool shouldRepaint(covariant _CampusAtmospherePainter oldDelegate) {
    return oldDelegate.program != program || oldDelegate.uniforms != uniforms;
  }
}
