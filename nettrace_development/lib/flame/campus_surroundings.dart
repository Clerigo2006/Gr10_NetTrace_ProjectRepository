import 'dart:math' as math;
import 'dart:ui';
import 'package:flame/components.dart';
import 'package:flame/game.dart';
import 'package:nettrace_development/flame/iso_map_component.dart';
import 'package:nettrace_development/state/app_state.dart';

/// Deterministic exterior ground perimeter extending ~18 tiles outside the
/// 120x100 Oroquieta campus: National Highway, approach road, coastal seawall,
/// Iligan Bay water, neighborhood cross-streets, sidewalks, and zebra markings.
class CampusSurroundingsGroundComponent extends PositionComponent
    with HasGameReference<FlameGame> {
  CampusSurroundingsGroundComponent({required this.mapRef}) : super(priority: -2);

  final IsoMapComponent mapRef;

  final Paint _grassPaint = Paint()..color = const Color(0xFF4B7F3D);
  final Paint _grassAltPaint = Paint()..color = const Color(0xFF538B44);
  final Paint _seaDeepPaint = Paint()..color = const Color(0xFF1A608B);
  final Paint _seaMidPaint = Paint()..color = const Color(0xFF237AA8);
  final Paint _seaShorePaint = Paint()..color = const Color(0xFF56B4C8);
  final Paint _wavePaint = Paint()
    ..color = const Color(0x66E0F7FA)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.6
    ..strokeCap = StrokeCap.round;
  final Paint _asphaltPaint = Paint()..color = const Color(0xFF3E444E);
  final Paint _sidewalkPaint = Paint()..color = const Color(0xFFAAB2BC);
  final Paint _curbPaint = Paint()
    ..color = const Color(0xFF77808C)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.6;
  final Paint _yellowLinePaint = Paint()
    ..color = const Color(0xFFE5B434)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.0;
  final Paint _whiteStripePaint = Paint()..color = const Color(0xFFDCE2EA);

  final Path _polyPath = Path();
  double _time = 0.0;

  @override
  void update(double dt) {
    super.update(dt);
    final double step = dt.clamp(0.0, 0.05);
    _time += NetTraceAppState.instance.backgroundMotion ? step : step * 0.25;
  }

  void _fillGridRect(
    Canvas canvas,
    double gx0,
    double gy0,
    double gx1,
    double gy1,
    Paint paint, {
    bool strokeOutline = false,
  }) {
    final p0 = mapRef.gridToWorld(gx0, gy0);
    final p1 = mapRef.gridToWorld(gx1, gy0);
    final p2 = mapRef.gridToWorld(gx1, gy1);
    final p3 = mapRef.gridToWorld(gx0, gy1);
    _polyPath.reset();
    _polyPath.moveTo(p0.x, p0.y);
    _polyPath.lineTo(p1.x, p1.y);
    _polyPath.lineTo(p2.x, p2.y);
    _polyPath.lineTo(p3.x, p3.y);
    _polyPath.close();
    canvas.drawPath(_polyPath, paint);
    if (strokeOutline) {
      canvas.drawPath(_polyPath, _curbPaint);
    }
  }

  Rect _gridBounds(double gx0, double gy0, double gx1, double gy1) {
    final p0 = mapRef.gridToWorld(gx0, gy0);
    final p1 = mapRef.gridToWorld(gx1, gy0);
    final p2 = mapRef.gridToWorld(gx1, gy1);
    final p3 = mapRef.gridToWorld(gx0, gy1);
    final double minX = math.min(math.min(p0.x, p1.x), math.min(p2.x, p3.x));
    final double maxX = math.max(math.max(p0.x, p1.x), math.max(p2.x, p3.x));
    final double minY = math.min(math.min(p0.y, p1.y), math.min(p2.y, p3.y));
    final double maxY = math.max(math.max(p0.y, p1.y), math.max(p2.y, p3.y));
    return Rect.fromLTRB(minX, minY, maxX, maxY);
  }

  void _drawDashedCenterline(
    Canvas canvas,
    double x0,
    double y0,
    double x1,
    double y1,
    int segments,
    Rect view,
  ) {
    if (!view.overlaps(_gridBounds(
      math.min(x0, x1) - 1,
      math.min(y0, y1) - 1,
      math.max(x0, x1) + 1,
      math.max(y0, y1) + 1,
    ))) {
      return;
    }
    for (int i = 0; i < segments; i += 2) {
      final double t0 = i / segments;
      final double t1 = math.min(1.0, (i + 1) / segments);
      final a = mapRef.gridToWorld(
        x0 + (x1 - x0) * t0,
        y0 + (y1 - y0) * t0,
      );
      final b = mapRef.gridToWorld(
        x0 + (x1 - x0) * t1,
        y0 + (y1 - y0) * t1,
      );
      canvas.drawLine(Offset(a.x, a.y), Offset(b.x, b.y), _yellowLinePaint);
    }
  }

  @override
  void render(Canvas canvas) {
    if (!mapRef.isLoadedMap) return;
    final Rect view = mapRef.visibleWorldRect(margin: 220.0);

    // 1. Wide outer grass ground apron eliminating black edges around the map
    _fillGridRect(canvas, -28.0, -28.0, 148.0, 128.0, _grassPaint);

    // Subtle exterior green lawn blocks south/west/east for textured ground
    const List<List<double>> lawnPatches = [
      [-18, 8, -7, 36],
      [-18, 44, -7, 70],
      [-18, 78, -7, 98],
      [126, 8, 137, 36],
      [126, 44, 137, 70],
      [126, 78, 137, 98],
      [2, 107, 19, 117],
      [26, 107, 55, 117],
      [64, 107, 91, 117],
      [98, 107, 118, 117],
    ];
    for (final p in lawnPatches) {
      if (view.overlaps(_gridBounds(p[0], p[1], p[2], p[3]))) {
        _fillGridRect(canvas, p[0], p[1], p[2], p[3], _grassAltPaint);
      }
    }

    // 2. North Iligan Bay seafront (coastal ocean + shoreline + seawall walk)
    if (view.overlaps(_gridBounds(-28.0, -26.0, 148.0, -4.5))) {
      _fillGridRect(canvas, -28.0, -26.0, 148.0, -7.2, _seaDeepPaint);
      _fillGridRect(canvas, -28.0, -10.5, 148.0, -6.4, _seaMidPaint);
      _fillGridRect(canvas, -28.0, -7.4, 148.0, -6.2, _seaShorePaint);
      _fillGridRect(
        canvas,
        -18.0,
        -6.2,
        138.0,
        -5.0,
        _sidewalkPaint,
        strokeOutline: true,
      );

      // Gentle animated sea shimmer lines
      final double drift = math.sin(_time * 1.4) * 0.25;
      for (int wx = -14; wx < 134; wx += 9) {
        final double wy = -12.0 - ((wx.abs() * 7) % 8).toDouble() + drift;
        final w0 = mapRef.gridToWorld(wx.toDouble(), wy);
        if (!view.contains(Offset(w0.x, w0.y))) continue;
        final w1 = mapRef.gridToWorld(wx + 3.4, wy);
        canvas.drawLine(Offset(w0.x, w0.y), Offset(w1.x, w1.y), _wavePaint);
      }
    }

    // 3. Exterior asphalt streets & concrete sidewalks around all 4 sides
    // North Coastal Blvd
    if (view.overlaps(_gridBounds(-18, -5.2, 138, 0.2))) {
      _fillGridRect(
        canvas,
        -18.0,
        -5.0,
        138.0,
        0.0,
        _sidewalkPaint,
        strokeOutline: true,
      );
      _fillGridRect(canvas, -18.0, -4.3, 138.0, -0.7, _asphaltPaint);
      _drawDashedCenterline(canvas, -16.0, -2.5, 136.0, -2.5, 48, view);
    }

    // West Perimeter St
    if (view.overlaps(_gridBounds(-7.0, -5.0, 0.2, 106.0))) {
      _fillGridRect(
        canvas,
        -6.8,
        -5.0,
        0.0,
        106.0,
        _sidewalkPaint,
        strokeOutline: true,
      );
      _fillGridRect(canvas, -6.0, -4.3, -0.8, 105.0, _asphaltPaint);
      _drawDashedCenterline(canvas, -3.4, -3.5, -3.4, 104.0, 36, view);
    }

    // East Perimeter Ave
    if (view.overlaps(_gridBounds(119.8, -5.0, 127.0, 106.0))) {
      _fillGridRect(
        canvas,
        120.0,
        -5.0,
        126.8,
        106.0,
        _sidewalkPaint,
        strokeOutline: true,
      );
      _fillGridRect(canvas, 120.8, -4.3, 126.0, 105.0, _asphaltPaint);
      _drawDashedCenterline(canvas, 123.4, -3.5, 123.4, 104.0, 36, view);
    }

    // South-West National Highway (main frontage outside campus fence)
    if (view.overlaps(_gridBounds(-18, 99.6, 138, 106.4))) {
      _fillGridRect(
        canvas,
        -18.0,
        99.8,
        138.0,
        106.2,
        _sidewalkPaint,
        strokeOutline: true,
      );
      _fillGridRect(canvas, -18.0, 100.7, 138.0, 105.3, _asphaltPaint);
      _drawDashedCenterline(canvas, -16.0, 103.0, 56.0, 103.0, 24, view);
      _drawDashedCenterline(canvas, 63.0, 103.0, 136.0, 103.0, 24, view);
    }

    // Main Gate connecting crosswalk & approach avenue south toward downtown
    if (view.overlaps(_gridBounds(55.5, 99.5, 63.5, 118.5))) {
      _fillGridRect(
        canvas,
        55.8,
        105.3,
        63.2,
        118.5,
        _sidewalkPaint,
        strokeOutline: true,
      );
      _fillGridRect(canvas, 57.0, 99.8, 62.0, 118.5, _asphaltPaint);
      _drawDashedCenterline(canvas, 59.5, 106.0, 59.5, 118.0, 6, view);

      // Highway pedestrian crosswalk stripes at the Main Gate entrance
      for (int s = 0; s < 5; s++) {
        final double sx = 57.35 + s * 0.92;
        _fillGridRect(canvas, sx, 100.9, sx + 0.48, 102.1, _whiteStripePaint);
      }
    }

    // Outer neighborhood cross-streets (east, west, and south blocks)
    const List<List<double>> crossStreets = [
      [-18.0, 38.0, -6.0, 42.0],
      [-18.0, 72.0, -6.0, 76.0],
      [126.0, 38.0, 138.0, 42.0],
      [126.0, 72.0, 138.0, 76.0],
      [20.0, 105.3, 24.5, 118.5],
      [92.0, 105.3, 96.5, 118.5],
    ];
    for (final cs in crossStreets) {
      if (!view.overlaps(_gridBounds(cs[0] - 1, cs[1] - 1, cs[2] + 1, cs[3] + 1))) {
        continue;
      }
      _fillGridRect(
        canvas,
        cs[0],
        cs[1],
        cs[2],
        cs[3],
        _sidewalkPaint,
        strokeOutline: true,
      );
      _fillGridRect(
        canvas,
        cs[0] + 0.4,
        cs[1] + 0.5,
        cs[2] - 0.4,
        cs[3] - 0.5,
        _asphaltPaint,
      );
    }
  }
}

enum _ExtKind {
  shophouse,
  tree,
  palm,
  lamp,
  car,
  boat,
}

class _ExtProp {
  const _ExtProp({
    required this.kind,
    required this.gx,
    required this.gy,
    required this.wTiles,
    required this.hTiles,
    required this.stories,
    required this.wallColor,
    required this.roofColor,
    required this.awningColor,
    required this.worldBounds,
    required this.phase,
    required this.alongU,
  });

  final _ExtKind kind;
  final double gx;
  final double gy;
  final double wTiles;
  final double hTiles;
  final double stories;
  final Color wallColor;
  final Color roofColor;
  final Color awningColor;
  final Rect worldBounds;
  final double phase;
  final bool alongU;
}

/// Deterministic exterior buildings, roadside trees, streetlamps, parked
/// vehicles, and moored coastal boats rendered cleanly behind or in front of
/// the 120x100 campus with full camera culling.
class CampusSurroundingsPropsComponent extends PositionComponent
    with HasGameReference<FlameGame> {
  CampusSurroundingsPropsComponent({
    required this.mapRef,
    required this.foreground,
  }) : super(priority: foreground ? 99985 : -1);

  final IsoMapComponent mapRef;
  final bool foreground;

  final List<_ExtProp> _props = <_ExtProp>[];
  bool _built = false;
  double _time = 0.0;

  final Paint _fillPaint = Paint();
  final Paint _shadowPaint = Paint()..color = const Color(0x46040814);
  final Paint _contactPaint = Paint()..color = const Color(0x6E040812);
  final Paint _windowPaint = Paint()..color = const Color(0xFF284664);
  final Paint _polePaint = Paint()
    ..color = const Color(0xFF39424E)
    ..strokeWidth = 2.6;
  final Paint _trunkPaint = Paint()
    ..color = const Color(0xFF6B482B)
    ..strokeCap = StrokeCap.round;
  final Paint _palmFrondLightPaint = Paint()
    ..color = const Color(0xFF47A44B)
    ..strokeWidth = 4.2
    ..strokeCap = StrokeCap.round;
  final Paint _palmFrondDarkPaint = Paint()
    ..color = const Color(0xFF327A36)
    ..strokeWidth = 4.2
    ..strokeCap = StrokeCap.round;
  final Paint _lampGlowPaint = Paint()..color = const Color(0xFFFFE58F);
  final Paint _outlinePaint = Paint()
    ..color = const Color(0x440B1220)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.0;
  final Path _path = Path();

  int get propCount {
    _ensureBuilt();
    return _props.length;
  }

  bool get allPropsStrictlyOutsideCampus {
    _ensureBuilt();
    for (final p in _props) {
      final bool insideX = p.gx + p.wTiles > 0.0 && p.gx < 120.0;
      final bool insideY = p.gy + p.hTiles > 0.0 && p.gy < 100.0;
      if (insideX && insideY) return false;
    }
    return true;
  }

  static Color _mulColor(Color c, double m) {
    return Color.fromARGB(
      (c.a * 255).round().clamp(0, 255),
      (c.r * 255 * m).round().clamp(0, 255),
      (c.g * 255 * m).round().clamp(0, 255),
      (c.b * 255 * m).round().clamp(0, 255),
    );
  }

  void _ensureBuilt() {
    if (_built || !mapRef.isLoadedMap) return;
    _built = true;

    const List<Color> wallPalette = [
      Color(0xFFE8DFD1),
      Color(0xFFD8E4EE),
      Color(0xFFF0E4C8),
      Color(0xFFDAE6DD),
      Color(0xFFE6D6CE),
    ];
    const List<Color> roofPalette = [
      Color(0xFFB85240),
      Color(0xFF355C8C),
      Color(0xFF3B7A68),
      Color(0xFF8C5A3C),
      Color(0xFF4C5B70),
    ];
    const List<Color> awningPalette = [
      Color(0xFFD97706),
      Color(0xFF0284C7),
      Color(0xFFDC2626),
      Color(0xFF0D9488),
    ];

    void addProp(_ExtKind kind, double gx, double gy,
        {double w = 1.0,
        double h = 1.0,
        double stories = 1.0,
        int paletteIdx = 0,
        bool alongU = true}) {
      // Split between background (north/west) and foreground (south/east)
      final bool isFront = (gy >= 99.8 && gx >= -6.0) || (gx >= 119.8 && gy >= -5.0);
      if (isFront != foreground) return;

      final p0 = mapRef.gridToWorld(gx, gy);
      final p2 = mapRef.gridToWorld(gx + w, gy + h);
      final pL = mapRef.gridToWorld(gx, gy + h);
      final pR = mapRef.gridToWorld(gx + w, gy);
      final double heightPx = kind == _ExtKind.shophouse
          ? stories * 44.0 + 28.0
          : (kind == _ExtKind.lamp ? 92.0 : 120.0);
      final double minX = math.min(math.min(p0.x, p2.x), math.min(pL.x, pR.x)) - 50.0;
      final double maxX = math.max(math.max(p0.x, p2.x), math.max(pL.x, pR.x)) + 40.0;
      final double minY = math.min(p0.y, pL.y) - heightPx;
      final double maxY = math.max(p2.y, pR.y) + 32.0;

      _props.add(
        _ExtProp(
          kind: kind,
          gx: gx,
          gy: gy,
          wTiles: w,
          hTiles: h,
          stories: stories,
          wallColor: wallPalette[paletteIdx % wallPalette.length],
          roofColor: roofPalette[(paletteIdx * 2 + 1) % roofPalette.length],
          awningColor: awningPalette[paletteIdx % awningPalette.length],
          worldBounds: Rect.fromLTRB(minX, minY, maxX, maxY),
          phase: (gx * 0.7 + gy * 1.1) % 6.28,
          alongU: alongU,
        ),
      );
    }

    int idx = 0;
    // South commercial district along National Highway (gy = 107.5..116, skipping cross-streets)
    for (int gx = -4; gx <= 120; gx += 9) {
      if ((gx >= 18 && gx <= 26) ||
          (gx >= 54 && gx <= 65) ||
          (gx >= 90 && gx <= 98)) {
        continue;
      }
      addProp(
        _ExtKind.shophouse,
        gx.toDouble(),
        107.4,
        w: 6.4,
        h: 4.8,
        stories: idx.isEven ? 2.0 : 1.0,
        paletteIdx: idx,
      );
      idx++;
    }

    // West residential & campus-border shophouses (gx = -16..-8.5)
    for (int gy = 4; gy <= 94; gy += 11) {
      if ((gy >= 36 && gy <= 44) || (gy >= 70 && gy <= 78)) continue;
      addProp(
        _ExtKind.shophouse,
        -14.2,
        gy.toDouble(),
        w: 5.8,
        h: 6.2,
        stories: idx % 3 == 0 ? 2.0 : 1.0,
        paletteIdx: idx,
      );
      idx++;
    }

    // East avenue boarding houses & print shops (gx = 127.5..135)
    for (int gy = 4; gy <= 96; gy += 11) {
      if ((gy >= 36 && gy <= 44) || (gy >= 70 && gy <= 78)) continue;
      addProp(
        _ExtKind.shophouse,
        127.6,
        gy.toDouble(),
        w: 5.8,
        h: 6.2,
        stories: idx.isOdd ? 2.0 : 1.0,
        paletteIdx: idx,
      );
      idx++;
    }

    // Roadside tropical trees & palms along outer sidewalks and seawall
    for (int gx = -6; gx <= 122; gx += 10) {
      if (gx >= 55 && gx <= 64) {
        addProp(_ExtKind.palm, gx.toDouble(), -5.6, w: 0.6, h: 0.6, paletteIdx: idx++);
        continue;
      }
      addProp(_ExtKind.palm, gx.toDouble(), -5.6, w: 0.6, h: 0.6, paletteIdx: idx++);
      addProp(_ExtKind.tree, gx.toDouble() + 2.5, 105.7, w: 0.8, h: 0.8, paletteIdx: idx++);
    }
    for (int gy = 6; gy <= 94; gy += 14) {
      addProp(_ExtKind.tree, -7.2, gy.toDouble(), w: 0.8, h: 0.8, paletteIdx: idx++);
      addProp(_ExtKind.tree, 126.4, gy.toDouble(), w: 0.8, h: 0.8, paletteIdx: idx++);
    }

    // Outer streetlamps along highway & coastal seawall
    for (int gx = 0; gx <= 118; gx += 16) {
      if (gx >= 55 && gx <= 63) continue;
      addProp(_ExtKind.lamp, gx.toDouble(), 105.5, w: 0.4, h: 0.4);
      addProp(_ExtKind.lamp, gx.toDouble() + 4.0, -5.3, w: 0.4, h: 0.4);
    }

    // Parked & cruising cars along exterior perimeter streets
    const List<List<dynamic>> extVehicles = [
      [14.0, 101.4, true, 0],
      [34.0, 103.6, true, 1],
      [78.0, 101.4, true, 2],
      [108.0, 103.6, true, 3],
      [-2.8, 52.0, false, 1],
      [121.6, 48.0, false, 2],
      [24.0, -3.4, true, 0],
      [88.0, -2.0, true, 3],
    ];
    for (final v in extVehicles) {
      final bool alongU = v[2] as bool;
      addProp(
        _ExtKind.car,
        (v[0] as num).toDouble(),
        (v[1] as num).toDouble(),
        w: alongU ? 3.8 : 1.7,
        h: alongU ? 1.7 : 3.8,
        paletteIdx: v[3] as int,
        alongU: alongU,
      );
    }

    // Moored Oroquieta bancas (fishing boats) along Iligan Bay water
    for (int bx = 12; bx <= 108; bx += 28) {
      addProp(_ExtKind.boat, bx.toDouble(), -11.5, w: 3.4, h: 1.4, paletteIdx: idx++);
    }

    _props.sort((a, b) => (a.gx + a.gy).compareTo(b.gx + b.gy));
  }

  @override
  void update(double dt) {
    super.update(dt);
    _ensureBuilt();
    final double step = dt.clamp(0.0, 0.05);
    _time += NetTraceAppState.instance.backgroundMotion ? step : step * 0.25;
  }

  Offset _p(double gx, double gy, double z) {
    final v = mapRef.gridToWorld(gx, gy);
    return Offset(v.x, v.y - z * 32.0);
  }

  void _quad(
    Canvas canvas,
    Offset a,
    Offset b,
    Offset c,
    Offset d,
    Color fill, {
    bool outline = true,
  }) {
    _path.reset();
    _path.moveTo(a.dx, a.dy);
    _path.lineTo(b.dx, b.dy);
    _path.lineTo(c.dx, c.dy);
    _path.lineTo(d.dx, d.dy);
    _path.close();
    _fillPaint.color = fill;
    canvas.drawPath(_path, _fillPaint);
    if (outline) canvas.drawPath(_path, _outlinePaint);
  }

  void _drawShophouse(Canvas canvas, _ExtProp prop) {
    final double x0 = prop.gx;
    final double y0 = prop.gy;
    final double x1 = x0 + prop.wTiles;
    final double y1 = y0 + prop.hTiles;
    final double zTop = prop.stories * 1.35 + 0.25;

    // Grounded directional cast shadow
    final Offset g0 = _p(x0, y0, 0);
    final Offset g2 = _p(x1, y1, 0);
    final Offset g3 = _p(x0, y1, 0);
    const double castX = 36.0;
    const double castY = 10.0;
    _path.reset();
    _path.moveTo(g0.dx, g0.dy);
    _path.lineTo(g0.dx - castX, g0.dy + castY);
    _path.lineTo(g3.dx - castX, g3.dy + castY);
    _path.lineTo(g2.dx - castX, g2.dy + castY);
    _path.lineTo(g2.dx, g2.dy);
    _path.lineTo(g3.dx, g3.dy);
    _path.close();
    canvas.drawPath(_path, _shadowPaint);

    // +v wall (faces lower-left) & +u wall (faces lower-right)
    _quad(
      canvas,
      _p(x0, y1, 0),
      _p(x1, y1, 0),
      _p(x1, y1, zTop),
      _p(x0, y1, zTop),
      _mulColor(prop.wallColor, 0.88),
    );
    _quad(
      canvas,
      _p(x1, y0, 0),
      _p(x1, y1, 0),
      _p(x1, y1, zTop),
      _p(x1, y0, zTop),
      _mulColor(prop.wallColor, 0.74),
    );

    // Gable/beveled roof overhang + solar-lit top slab
    final double overhang = 0.25;
    _quad(
      canvas,
      _p(x0 - overhang, y0 - overhang, zTop),
      _p(x1 + overhang, y0 - overhang, zTop),
      _p(x1 + overhang, y1 + overhang, zTop),
      _p(x0 - overhang, y1 + overhang, zTop),
      prop.roofColor,
    );
    // Raised inner roof deck
    _quad(
      canvas,
      _p(x0 + 0.55, y0 + 0.55, zTop + 0.28),
      _p(x1 - 0.55, y0 + 0.55, zTop + 0.28),
      _p(x1 - 0.55, y1 - 0.55, zTop + 0.28),
      _p(x0 + 0.55, y1 - 0.55, zTop + 0.28),
      _mulColor(prop.roofColor, 1.12),
    );

    // Storefront awning + glass windows on sunlit +v wall
    _quad(
      canvas,
      _p(x0 + 0.5, y1, 0.88),
      _p(x1 - 0.5, y1, 0.88),
      _p(x1 - 0.5, y1 + 0.45, 0.68),
      _p(x0 + 0.5, y1 + 0.45, 0.68),
      prop.awningColor,
    );
    final int floors = prop.stories.round();
    for (int f = 0; f < floors; f++) {
      final double wz0 = f == 0 ? 0.28 : 1.55;
      final double wz1 = f == 0 ? 0.66 : 2.15;
      for (int k = 0; k < 2; k++) {
        final double wx0 = x0 + 0.9 + k * 2.2;
        _quad(
          canvas,
          _p(wx0, y1 + 0.02, wz0),
          _p(wx0 + 1.2, y1 + 0.02, wz0),
          _p(wx0 + 1.2, y1 + 0.02, wz1),
          _p(wx0, y1 + 0.02, wz1),
          _windowPaint.color,
          outline: false,
        );
      }
    }
  }

  void _drawTreeOrPalm(Canvas canvas, _ExtProp prop, {required bool palm}) {
    final Offset root = _p(prop.gx, prop.gy, 0);
    final bool motion = NetTraceAppState.instance.backgroundMotion;
    final double sway = motion ? math.sin(_time * 1.6 + prop.phase) * 2.8 : 0.0;

    // Grounded cast shadow & trunk root contact
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(root.dx - 16.0 + sway * 0.7, root.dy + 4.0),
        width: palm ? 26.0 : 32.0,
        height: 11.0,
      ),
      _shadowPaint,
    );
    canvas.drawOval(
      Rect.fromCenter(center: root, width: 12.0, height: 5.5),
      _contactPaint,
    );

    final Offset top = Offset(root.dx + sway, root.dy - (palm ? 78.0 : 54.0));
    _trunkPaint.strokeWidth = palm ? 4.0 : 5.5;
    canvas.drawLine(root, top, _trunkPaint);

    if (palm) {
      for (int f = 0; f < 5; f++) {
        final double a = (f * math.pi * 0.4) + 0.25;
        final Offset tip = Offset(
          top.dx + math.cos(a) * 24.0,
          top.dy + math.sin(a) * 11.0 + 6.0,
        );
        canvas.drawLine(
          top,
          tip,
          f.isEven ? _palmFrondLightPaint : _palmFrondDarkPaint,
        );
      }
    } else {
      _fillPaint.color = const Color(0xFF2F6E34);
      canvas.drawCircle(Offset(top.dx - 6, top.dy + 4), 17.0, _fillPaint);
      _fillPaint.color = const Color(0xFF439144);
      canvas.drawCircle(Offset(top.dx + 6, top.dy + 2), 16.0, _fillPaint);
      _fillPaint.color = const Color(0xFF58AF52);
      canvas.drawCircle(Offset(top.dx, top.dy - 7), 15.0, _fillPaint);
    }
  }

  void _drawLamp(Canvas canvas, _ExtProp prop) {
    final Offset root = _p(prop.gx, prop.gy, 0);
    canvas.drawOval(
      Rect.fromCenter(center: Offset(root.dx - 16.0, root.dy + 4.0), width: 22, height: 6),
      _shadowPaint,
    );
    canvas.drawOval(
      Rect.fromCenter(center: root, width: 9.0, height: 4.0),
      _contactPaint,
    );
    final Offset head = Offset(root.dx, root.dy - 58.0);
    canvas.drawLine(root, head, _polePaint);
    canvas.drawCircle(head, 4.0, _lampGlowPaint);
  }

  void _drawExteriorCar(Canvas canvas, _ExtProp prop) {
    final double x0 = prop.gx;
    final double y0 = prop.gy;
    final double x1 = x0 + prop.wTiles;
    final double y1 = y0 + prop.hTiles;

    // Grounded undercarriage shadow
    _quad(
      canvas,
      _p(x0 + 0.08, y0 + 0.08, 0),
      _p(x1 - 0.08, y0 + 0.08, 0),
      _p(x1 - 0.08, y1 - 0.08, 0),
      _p(x0 + 0.08, y1 - 0.08, 0),
      _contactPaint.color,
      outline: false,
    );

    const List<Color> bodyColors = [
      Color(0xFFC83737),
      Color(0xFFDFE6EE),
      Color(0xFF28589E),
      Color(0xFF3E4652),
    ];
    final Color body = bodyColors[prop.phase.round().abs() % bodyColors.length];
    _quad(
      canvas,
      _p(x0 + 0.1, y1 - 0.1, 0.16),
      _p(x1 - 0.1, y1 - 0.1, 0.16),
      _p(x1 - 0.1, y1 - 0.1, 0.58),
      _p(x0 + 0.1, y1 - 0.1, 0.58),
      _mulColor(body, 0.85),
    );
    _quad(
      canvas,
      _p(x1 - 0.1, y0 + 0.1, 0.16),
      _p(x1 - 0.1, y1 - 0.1, 0.16),
      _p(x1 - 0.1, y1 - 0.1, 0.58),
      _p(x1 - 0.1, y0 + 0.1, 0.58),
      _mulColor(body, 0.72),
    );
    _quad(
      canvas,
      _p(x0 + 0.1, y0 + 0.1, 0.58),
      _p(x1 - 0.1, y0 + 0.1, 0.58),
      _p(x1 - 0.1, y1 - 0.1, 0.58),
      _p(x0 + 0.1, y1 - 0.1, 0.58),
      body,
    );
    // Cabin top
    final double cx0 = prop.alongU ? x0 + 0.9 : x0 + 0.22;
    final double cx1 = prop.alongU ? x1 - 0.9 : x1 - 0.22;
    final double cy0 = prop.alongU ? y0 + 0.22 : y0 + 0.9;
    final double cy1 = prop.alongU ? y1 - 0.22 : y1 - 0.9;
    _quad(
      canvas,
      _p(cx0, cy1, 0.58),
      _p(cx1, cy1, 0.58),
      _p(cx1, cy1, 0.96),
      _p(cx0, cy1, 0.96),
      _windowPaint.color,
    );
    _quad(
      canvas,
      _p(cx1, cy0, 0.58),
      _p(cx1, cy1, 0.58),
      _p(cx1, cy1, 0.96),
      _p(cx1, cy0, 0.96),
      _windowPaint.color,
    );
    _quad(
      canvas,
      _p(cx0, cy0, 0.96),
      _p(cx1, cy0, 0.96),
      _p(cx1, cy1, 0.96),
      _p(cx0, cy1, 0.96),
      _mulColor(body, 1.06),
    );
  }

  void _drawBoat(Canvas canvas, _ExtProp prop) {
    final bool motion = NetTraceAppState.instance.backgroundMotion;
    final double bob = motion ? math.sin(_time * 1.8 + prop.phase) * 0.08 : 0.0;
    final double x0 = prop.gx;
    final double x1 = x0 + prop.wTiles;
    final double ym = prop.gy + prop.hTiles * 0.5;
    _quad(
      canvas,
      _p(x0, ym, bob),
      _p(x0 + 0.7, ym - 0.5, 0.25 + bob),
      _p(x1 - 0.7, ym - 0.5, 0.25 + bob),
      _p(x1, ym, 0.22 + bob),
      const Color(0xFFE5EDF5),
    );
    _quad(
      canvas,
      _p(x0, ym, bob),
      _p(x0 + 0.7, ym + 0.5, 0.25 + bob),
      _p(x1 - 0.7, ym + 0.5, 0.25 + bob),
      _p(x1, ym, 0.22 + bob),
      const Color(0xFF2B6CB0),
    );
  }

  @override
  void render(Canvas canvas) {
    if (!mapRef.isLoadedMap) return;
    _ensureBuilt();
    final Rect view = mapRef.visibleWorldRect(margin: 220.0);

    for (final prop in _props) {
      if (!view.overlaps(prop.worldBounds)) continue;
      switch (prop.kind) {
        case _ExtKind.shophouse:
          _drawShophouse(canvas, prop);
          break;
        case _ExtKind.tree:
          _drawTreeOrPalm(canvas, prop, palm: false);
          break;
        case _ExtKind.palm:
          _drawTreeOrPalm(canvas, prop, palm: true);
          break;
        case _ExtKind.lamp:
          _drawLamp(canvas, prop);
          break;
        case _ExtKind.car:
          _drawExteriorCar(canvas, prop);
          break;
        case _ExtKind.boat:
          _drawBoat(canvas, prop);
          break;
      }
    }
  }
}

/// Animated 3D isometric Oroquieta City Transit coach that delivers the
/// newly oriented intern to the school gate curb after the White Room tutorial
/// and pulls away down the National Highway as the player walks inside.
class ArrivalBusComponent extends PositionComponent
    with HasGameReference<FlameGame> {
  ArrivalBusComponent({
    required this.mapRef,
    this.startGx = 39.5,
    this.stopGx = 56.2,
    this.exitGx = 84.0,
    this.laneGy = 101.6,
    this.onFrameUpdate,
    this.onDropOff,
    this.onWalkComplete,
  })  : busGx = startGx,
        super(priority: 99986);

  final IsoMapComponent mapRef;
  final double startGx;
  final double stopGx;
  final double exitGx;
  final double laneGy;

  /// Called every tick with `(busGx, walkT, inWalkPhase)`.
  final void Function(double busGx, double walkT, bool inWalkPhase)?
      onFrameUpdate;
  final VoidCallback? onDropOff;
  final VoidCallback? onWalkComplete;

  static const double _approachEndSec = 1.55;
  static const double _dropStopEndSec = 2.15;
  static const double _walkEndSec = 3.30;
  static const double _departEndSec = 5.10;

  double elapsed = 0.0;
  double busGx;
  double _wheelAngle = 0.0;
  bool _droppedOff = false;
  bool _walkFinished = false;
  bool _finished = false;

  final Paint _fillPaint = Paint();
  final Paint _shadowPaint = Paint()..color = const Color(0x36040814);
  final Paint _contactPaint = Paint()..color = const Color(0x78040812);
  final Paint _outlinePaint = Paint()
    ..color = const Color(0x660B1220)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.0;
  final Paint _beamPaint = Paint()..blendMode = BlendMode.plus;
  final Paint _wheelPaint = Paint()..color = const Color(0xFF232732);
  final Paint _rimPaint = Paint()..color = const Color(0xFFC8D2E0);
  final Paint _exhaustPaint = Paint()..color = const Color(0x66CBD5E1);
  final Path _path = Path();

  bool get braking =>
      (elapsed >= 0.95 && elapsed < _dropStopEndSec + 0.12);
  bool get doorOpen =>
      elapsed >= _approachEndSec + 0.06 && elapsed < _dropStopEndSec + 0.14;

  void finishImmediately() {
    if (_finished) return;
    _finished = true;
    if (!_droppedOff) {
      _droppedOff = true;
      onDropOff?.call();
    }
    if (!_walkFinished) {
      _walkFinished = true;
      onWalkComplete?.call();
    }
    removeFromParent();
  }

  @override
  void onRemove() {
    if (!_finished) {
      _finished = true;
      if (!_droppedOff) {
        _droppedOff = true;
        onDropOff?.call();
      }
      if (!_walkFinished) {
        _walkFinished = true;
        onWalkComplete?.call();
      }
    }
    super.onRemove();
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (_finished || !mapRef.isLoadedMap) return;

    final double step = dt.clamp(0.0, 0.05);
    elapsed += step;

    final double prevGx = busGx;
    if (elapsed < _approachEndSec) {
      final double t = (elapsed / _approachEndSec).clamp(0.0, 1.0);
      final double ease = 1.0 - math.pow(1.0 - t, 3).toDouble();
      busGx = startGx + (stopGx - startGx) * ease;
      onFrameUpdate?.call(busGx, 0.0, false);
    } else if (elapsed < _dropStopEndSec) {
      busGx = stopGx;
      if (!_droppedOff && elapsed >= _approachEndSec + 0.22) {
        _droppedOff = true;
        onDropOff?.call();
      }
      onFrameUpdate?.call(busGx, 0.0, false);
    } else if (elapsed < _departEndSec) {
      if (!_droppedOff) {
        _droppedOff = true;
        onDropOff?.call();
      }
      final double depT =
          ((elapsed - _dropStopEndSec - 0.15) / (_departEndSec - _dropStopEndSec - 0.15))
              .clamp(0.0, 1.0);
      final double easeIn = depT * depT;
      busGx = stopGx + (exitGx - stopGx) * easeIn;

      final double walkT =
          ((elapsed - _dropStopEndSec) / (_walkEndSec - _dropStopEndSec))
              .clamp(0.0, 1.0);
      onFrameUpdate?.call(busGx, walkT, true);

      if (!_walkFinished && elapsed >= _walkEndSec) {
        _walkFinished = true;
        onWalkComplete?.call();
      }
    } else {
      if (!_droppedOff) {
        _droppedOff = true;
        onDropOff?.call();
      }
      if (!_walkFinished) {
        _walkFinished = true;
        onWalkComplete?.call();
      }
      _finished = true;
      removeFromParent();
      return;
    }

    _wheelAngle += (busGx - prevGx) * 3.8;
  }

  Offset _p(double gx, double gy, double z) {
    final v = mapRef.gridToWorld(gx, gy);
    return Offset(v.x, v.y - z * 32.0);
  }

  void _quad(
    Canvas canvas,
    Offset a,
    Offset b,
    Offset c,
    Offset d,
    Color fill, {
    bool outline = false,
  }) {
    _path.reset();
    _path.moveTo(a.dx, a.dy);
    _path.lineTo(b.dx, b.dy);
    _path.lineTo(c.dx, c.dy);
    _path.lineTo(d.dx, d.dy);
    _path.close();
    _fillPaint.color = fill;
    canvas.drawPath(_path, _fillPaint);
    if (outline) canvas.drawPath(_path, _outlinePaint);
  }

  void _box(
    Canvas canvas,
    double u0,
    double u1,
    double v0,
    double v1,
    double z0,
    double z1,
    Color top,
    Color uFace,
    Color vFace,
  ) {
    _quad(
      canvas,
      _p(u0, v1, z0),
      _p(u1, v1, z0),
      _p(u1, v1, z1),
      _p(u0, v1, z1),
      vFace,
      outline: true,
    );
    _quad(
      canvas,
      _p(u1, v0, z0),
      _p(u1, v1, z0),
      _p(u1, v1, z1),
      _p(u1, v0, z1),
      uFace,
      outline: true,
    );
    _quad(
      canvas,
      _p(u0, v0, z1),
      _p(u1, v0, z1),
      _p(u1, v1, z1),
      _p(u0, v1, z1),
      top,
      outline: true,
    );
  }

  void _drawWheel(Canvas canvas, double ux, double vy) {
    final Offset center = _p(ux, vy, 0.34);
    canvas.drawOval(
      Rect.fromCenter(center: center, width: 20.0, height: 15.0),
      _wheelPaint,
    );
    canvas.drawOval(
      Rect.fromCenter(center: center, width: 10.5, height: 7.5),
      _rimPaint,
    );
    // Rotating spoke highlight
    final double sx = math.cos(_wheelAngle) * 3.5;
    final double sy = math.sin(_wheelAngle) * 2.5;
    canvas.drawCircle(
      Offset(center.dx + sx, center.dy + sy),
      1.6,
      _wheelPaint,
    );
  }

  @override
  void render(Canvas canvas) {
    if (!mapRef.isLoadedMap || _finished) return;

    final double u0 = busGx - 2.65;
    final double u1 = busGx + 2.65;
    final double v0 = laneGy - 0.85;
    final double v1 = laneGy + 0.85;
    final double zBot = 0.30;
    final double zBelt = 1.04;
    final double zTop = 1.88;
    final double noseTop = u1 - 0.28;

    // Directional cast shadow + dark undercarriage shadow on asphalt
    final Offset s0 = _p(u0, v0, 0);
    final Offset s2 = _p(u1, v1, 0);
    final Offset s3 = _p(u0, v1, 0);
    _path.reset();
    _path.moveTo(s0.dx, s0.dy);
    _path.lineTo(s0.dx - 22.0, s0.dy + 6.0);
    _path.lineTo(s3.dx - 22.0, s3.dy + 6.0);
    _path.lineTo(s2.dx - 22.0, s2.dy + 6.0);
    _path.lineTo(s2.dx, s2.dy);
    _path.lineTo(s3.dx, s3.dy);
    _path.close();
    canvas.drawPath(_path, _shadowPaint);
    _quad(
      canvas,
      _p(u0 + 0.1, v0 + 0.1, 0),
      _p(u1 - 0.1, v0 + 0.1, 0),
      _p(u1 - 0.1, v1 - 0.1, 0),
      _p(u0 + 0.1, v1 - 0.1, 0),
      _contactPaint.color,
    );

    // Subtle exhaust puff trail behind rear bumper while rolling
    if (!braking && elapsed < _departEndSec - 0.3) {
      final double p1 = (elapsed * 3.0) % 1.0;
      final Offset ex = _p(u0 - 0.25 - p1 * 0.9, v1 - 0.3, 0.28 + p1 * 0.2);
      canvas.drawCircle(ex, 4.5 + p1 * 4.5, _exhaustPaint);
    }

    // Additive warm headlight cones spilled onto road in front of the coach
    _beamPaint.color = const Color(0x28FFF2B2);
    _path.reset();
    _path.moveTo(_p(u1, v0 + 0.15, 0.02).dx, _p(u1, v0 + 0.15, 0.02).dy);
    _path.lineTo(_p(u1 + 2.4, v0 - 0.15, 0.02).dx, _p(u1 + 2.4, v0 - 0.15, 0.02).dy);
    _path.lineTo(_p(u1 + 2.4, v1 + 0.15, 0.02).dx, _p(u1 + 2.4, v1 + 0.15, 0.02).dy);
    _path.lineTo(_p(u1, v1 - 0.15, 0.02).dx, _p(u1, v1 - 0.15, 0.02).dy);
    _path.close();
    canvas.drawPath(_path, _beamPaint);

    // Dark lower chassis bumper & wheel skirts
    _box(
      canvas,
      u0 - 0.05,
      u1 + 0.05,
      v0 - 0.02,
      v1 + 0.02,
      0.20,
      zBot + 0.05,
      const Color(0xFF39424E),
      const Color(0xFF28303B),
      const Color(0xFF313A47),
    );

    // Lower body: Royal-Blue & Cream Oroquieta City Transit coach livery
    _box(
      canvas,
      u0,
      u1,
      v0,
      v1,
      zBot,
      zBelt,
      const Color(0xFFF1F5F9),
      const Color(0xFF1D4E89),
      const Color(0xFF2563EB),
    );
    // Gold transit stripe along +v flank & +u nose
    _quad(
      canvas,
      _p(u0, v1 + 0.01, 0.62),
      _p(u1, v1 + 0.01, 0.62),
      _p(u1, v1 + 0.01, 0.74),
      _p(u0, v1 + 0.01, 0.74),
      const Color(0xFFFBBF24),
    );
    _quad(
      canvas,
      _p(u1 + 0.01, v0, 0.62),
      _p(u1 + 0.01, v1, 0.62),
      _p(u1 + 0.01, v1, 0.74),
      _p(u1 + 0.01, v0, 0.74),
      const Color(0xFFD97706),
    );

    // Upper passenger greenhouse with sloped front windshield
    _quad(
      canvas,
      _p(u0, v1, zBelt),
      _p(u1, v1, zBelt),
      _p(noseTop, v1, zTop),
      _p(u0, v1, zTop),
      const Color(0xFFE2E8F0),
      outline: true,
    );
    _quad(
      canvas,
      _p(u1, v0, zBelt),
      _p(u1, v1, zBelt),
      _p(noseTop, v1, zTop),
      _p(noseTop, v0, zTop),
      const Color(0xFFCBD5E1),
      outline: true,
    );
    _quad(
      canvas,
      _p(u0, v0, zTop),
      _p(noseTop, v0, zTop),
      _p(noseTop, v1, zTop),
      _p(u0, v1, zTop),
      const Color(0xFFF8FAFC),
      outline: true,
    );

    // Tinted side windows & folding entry door glow
    _quad(
      canvas,
      _p(u0 + 0.16, v1 + 0.01, 1.12),
      _p(u1 - 0.16, v1 + 0.01, 1.12),
      _p(noseTop - 0.14, v1 + 0.01, 1.70),
      _p(u0 + 0.16, v1 + 0.01, 1.70),
      const Color(0xFF1E3A5F),
    );
    for (final double offset in [0.9, 1.75, 2.6, 3.45, 4.25]) {
      final double mx = u0 + offset;
      _quad(
        canvas,
        _p(mx, v1 + 0.015, 1.10),
        _p(mx + 0.08, v1 + 0.015, 1.10),
        _p(mx + 0.08, v1 + 0.015, 1.72),
        _p(mx, v1 + 0.015, 1.72),
        const Color(0xFFE2E8F0),
      );
    }

    // Folding entry door indicator (lights warm inside when open at gate curb)
    _quad(
      canvas,
      _p(u1 - 1.05, v1 + 0.012, 0.34),
      _p(u1 - 0.50, v1 + 0.012, 0.34),
      _p(u1 - 0.50, v1 + 0.012, 1.72),
      _p(u1 - 1.05, v1 + 0.012, 1.72),
      doorOpen ? const Color(0xFFFDE68A) : const Color(0xFF28384E),
    );

    // Front panoramic windshield + route header + glowing headlights
    _quad(
      canvas,
      _p(u1 - 0.03, v0 + 0.12, 1.12),
      _p(u1 - 0.03, v1 - 0.12, 1.12),
      _p(noseTop + 0.03, v1 - 0.14, 1.68),
      _p(noseTop + 0.03, v0 + 0.14, 1.68),
      const Color(0xFF1E3A5F),
    );
    _quad(
      canvas,
      _p(noseTop + 0.02, v0 + 0.36, 1.72),
      _p(noseTop + 0.02, v1 - 0.36, 1.72),
      _p(noseTop + 0.01, v1 - 0.38, 1.82),
      _p(noseTop + 0.01, v0 + 0.38, 1.82),
      const Color(0xFFF59E0B),
    );
    // Dual front headlights
    _quad(
      canvas,
      _p(u1 + 0.015, v0 + 0.16, 0.38),
      _p(u1 + 0.015, v0 + 0.38, 0.38),
      _p(u1 + 0.015, v0 + 0.38, 0.52),
      _p(u1 + 0.015, v0 + 0.16, 0.52),
      const Color(0xFFFEF08A),
    );
    _quad(
      canvas,
      _p(u1 + 0.015, v1 - 0.38, 0.38),
      _p(u1 + 0.015, v1 - 0.16, 0.38),
      _p(u1 + 0.015, v1 - 0.16, 0.52),
      _p(u1 + 0.015, v1 - 0.38, 0.52),
      const Color(0xFFFEF08A),
    );
    // Glowing red brake taillight corner
    if (braking) {
      _quad(
        canvas,
        _p(u0 - 0.01, v1 + 0.012, 0.42),
        _p(u0 + 0.22, v1 + 0.012, 0.42),
        _p(u0 + 0.22, v1 + 0.012, 0.56),
        _p(u0 - 0.01, v1 + 0.012, 0.56),
        const Color(0xFFEF4444),
      );
    }

    // Twin rooftop AC units
    _box(
      canvas,
      u0 + 1.05,
      u0 + 2.15,
      v0 + 0.26,
      v1 - 0.26,
      zTop,
      zTop + 0.14,
      const Color(0xFFE2E8F0),
      const Color(0xFFCBD5E1),
      const Color(0xFFD5DFEC),
    );
    _box(
      canvas,
      u0 + 2.65,
      u0 + 3.70,
      v0 + 0.26,
      v1 - 0.26,
      zTop,
      zTop + 0.14,
      const Color(0xFFE2E8F0),
      const Color(0xFFCBD5E1),
      const Color(0xFFD5DFEC),
    );

    // Animated tires on +v street side
    _drawWheel(canvas, u0 + 1.15, v1 + 0.02);
    _drawWheel(canvas, u1 - 1.35, v1 + 0.02);
  }
}
