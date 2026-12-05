import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/cache.dart';
import 'package:flame/components.dart';
import 'package:flame/game.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:nettrace_development/flame/flame_sprite_registry.dart';
import 'package:nettrace_development/state/app_state.dart';

class IsoMapDoor {
  const IsoMapDoor({
    required this.rect,
    required this.toFolder,
    required this.label,
    required this.spawnThere,
  });

  final List<double> rect; // [x, y, w, h] in grid tiles
  final String? toFolder; // 'campus' or 'rooms/<id>'
  final String label;
  final List<double> spawnThere; // [gx, gy]

  double get centerX => rect[0] + rect[2] / 2;
  double get centerY => rect[1] + rect[3] / 2;
}

class IsoNpcSpawn {
  IsoNpcSpawn({
    required this.rawId,
    required this.spriteId,
    required this.gx,
    required this.gy,
    required this.dir,
  });

  final String rawId;
  final String spriteId;
  double gx;
  double gy;
  final String dir;
}

class IsoObjectEntry {
  IsoObjectEntry({
    required this.name,
    required this.fp,
    required this.priority,
    required this.solid,
    required this.occluder,
    required this.sprite,
    required this.basePos,
    required this.phase,
  });

  final String name;
  final List<double> fp; // [x0, y0, x1, y1] in grid tiles
  final int priority;
  final bool solid;
  final bool occluder;
  final SpriteComponent sprite;
  final Vector2 basePos;
  final double phase;
  double fade = 1.0;
  double interactBounceSec = 0.0;

  double get centerGx => (fp[0] + fp[2]) / 2;
  double get centerGy => (fp[1] + fp[3]) / 2;

  Rect get worldBounds => Rect.fromLTWH(
    basePos.x - sprite.size.x * 0.5,
    basePos.y - sprite.size.y,
    sprite.size.x,
    sprite.size.y,
  );

  void triggerInteractBounce() {
    interactBounceSec = 0.34;
  }
}

/// Loads an exported NetTrace map (`campus` or `rooms/<id>`) into Flutter Flame,
/// supporting viewport-cached tilemaps, room floor/wall layers, multi-atlas
/// objects, GPU texture tracking/eviction, collision, doors, and occluder fade.
class IsoMapComponent extends PositionComponent
    with HasGameReference<FlameGame> {
  IsoMapComponent(this.folder);

  final String folder;
  late final Map<String, dynamic> data;
  late final double ox;
  late final double oy;
  late final List<double> bounds;

  final List<IsoObjectEntry> objects = [];
  final List<IsoObjectEntry> _occluders = [];
  final List<IsoObjectEntry> _swayObjects = [];
  final List<IsoObjectEntry> _rumbleObjects = [];
  final List<List<double>> solids = [];
  final List<IsoMapDoor> doors = [];
  final List<IsoNpcSpawn> npcSpawns = [];
  final Set<String> loadedImageKeys = {};
  List<double>? playerStartCoord;

  double fadeAlpha = 0.30;
  double fadeSpeed = 8.0;
  double _animTime = 0.0;
  Vector2 playerFeet = Vector2.zero();
  Rect playerBox = Rect.zero;
  bool isLoadedMap = false;

  Future<Image> _loadCachedImage(String key) async {
    loadedImageKeys.add(key);
    return game.images.load(key);
  }

  void evictImages(Images images) {
    for (final key in loadedImageKeys) {
      images.clear(key);
    }
    loadedImageKeys.clear();
  }

  @override
  Future<void> onLoad() async {
    final rawJson = await rootBundle.loadString(
      'assets/images/$folder/map.json',
    );
    data = jsonDecode(rawJson) as Map<String, dynamic>;

    final originList = data['origin'] as List<dynamic>;
    ox = (originList[0] as num).toDouble();
    oy = (originList[1] as num).toDouble();

    final fadeCfg = data['occluder_fade'] as Map<String, dynamic>?;
    if (fadeCfg != null) {
      fadeAlpha = (fadeCfg['alpha'] as num).toDouble();
      fadeSpeed = (fadeCfg['speed'] as num).toDouble();
    }

    bounds = (data['bounds'] as List<dynamic>)
        .map((e) => (e as num).toDouble())
        .toList();
    final sizeList = data['size'] as List<dynamic>;
    size = Vector2(
      (sizeList[0] as num).toDouble(),
      (sizeList[1] as num).toDouble(),
    );

    // 1. Optional Isometric Diamond Tilemap (`tiles.png`) for 120x100 Campus
    final tm = data['tilemap'] as Map<String, dynamic>?;
    if (tm != null) {
      final tilesImg = await _loadCachedImage('$folder/${tm['image']}');
      final baseList = tm['base'] as List<dynamic>?;
      final baseColor = (baseList != null && baseList.length >= 3)
          ? Color.fromARGB(
              255,
              (baseList[0] as num).toInt(),
              (baseList[1] as num).toInt(),
              (baseList[2] as num).toInt(),
            )
          : const Color(0xFF5E9846);
      await add(
        _IsoTilemapComponent(
          tilesImage: tilesImg,
          cols: (tm['cols'] as num).toInt(),
          gridW: (tm['w'] as num).toInt(),
          gridH: (tm['h'] as num).toInt(),
          ox: ox,
          oy: oy,
          baseColor: baseColor,
          cells: (tm['data'] as List<dynamic>)
              .map((e) => (e as num).toInt())
              .toList(growable: false),
          mapRef: this,
        ),
      );
    }

    // 2. Floor, Walls, Lights, and Background Layers
    for (final l in (data['layers'] as List<dynamic>? ?? const [])) {
      final layer = l as Map<String, dynamic>;
      final img = await _loadCachedImage('$folder/${layer['image']}');
      final paint = FlameSpriteRegistry.pixelPaint();
      if (layer['blend'] == 'plus') {
        paint.blendMode = BlendMode.plus;
      }
      await add(
        SpriteComponent(
          sprite: Sprite(img),
          position: Vector2(
            ((layer['x'] as num?) ?? 0).toDouble(),
            ((layer['y'] as num?) ?? 0).toDouble(),
          ),
          priority: (layer['priority'] as num).toInt(),
          paint: paint,
        ),
      );
    }

    // 3. Depth-Sorted Object Atlas Slices (`objects.png` or `bld_*.png` / `props.png`)
    final atlasCache = <String, Image>{};
    for (final rawObj in (data['objects'] as List<dynamic>)) {
      final o = rawObj as Map<String, dynamic>;
      final imgName = (o['image'] as String?) ?? 'objects.png';
      final atlas = atlasCache[imgName] ??= await _loadCachedImage(
        '$folder/$imgName',
      );
      final a = o['atlas'] as Map<String, dynamic>;
      final double oxPos = (o['x'] as num).toDouble();
      final double oyPos = (o['y'] as num).toDouble();
      final double ow = (o['w'] as num).toDouble();
      final double oh = (o['h'] as num).toDouble();
      final basePos = Vector2(oxPos + ow * 0.5, oyPos + oh);
      final sc = SpriteComponent(
        sprite: Sprite(
          atlas,
          srcPosition: Vector2(
            (a['x'] as num).toDouble(),
            (a['y'] as num).toDouble(),
          ),
          srcSize: Vector2(
            (a['w'] as num).toDouble(),
            (a['h'] as num).toDouble(),
          ),
        ),
        anchor: Anchor.bottomCenter,
        position: basePos.clone(),
        size: Vector2(ow, oh),
        priority: (o['priority'] as num).toInt(),
        paint: FlameSpriteRegistry.pixelPaint(),
      );
      await add(sc);
      final fp = (o['footprint'] as List<dynamic>)
          .map((e) => (e as num).toDouble())
          .toList();
      final name = o['name'] as String;
      final entry = IsoObjectEntry(
        name: name,
        fp: fp,
        priority: (o['priority'] as num).toInt(),
        solid: o['solid'] == true,
        occluder: o['occluder'] == true,
        sprite: sc,
        basePos: basePos,
        phase:
            (fp.isNotEmpty ? fp[0] * 1.7 : 0.0) +
            (fp.length > 1 ? fp[1] * 2.3 : 0.0),
      );
      objects.add(entry);
      if (entry.occluder) {
        _occluders.add(entry);
      }
      if (name == 'tree' ||
          name == 'plant' ||
          name == 'hedge' ||
          name == 'flagpole') {
        _swayObjects.add(entry);
      } else if (name == 'shuttle' || name == 'jeepney') {
        _rumbleObjects.add(entry);
      }
    }

    // 4. Collision Rectangles
    for (final r in (data['collision'] as List<dynamic>)) {
      solids.add(
        (r as List<dynamic>).map((e) => (e as num).toDouble()).toList(),
      );
    }

    // 5. Doors & Stairs
    final rawDoors = data['doors'];
    final doorList = rawDoors is List<dynamic>
        ? rawDoors
        : (rawDoors is Map<String, dynamic> ? [rawDoors] : const []);
    for (final rawD in doorList) {
      final d = rawD as Map<String, dynamic>;
      final rect = (d['rect'] as List<dynamic>)
          .map((e) => (e as num).toDouble())
          .toList();
      final spawnRaw = d['spawn_there'] as List<dynamic>?;
      doors.add(
        IsoMapDoor(
          rect: rect,
          toFolder: d['to'] as String?,
          label: (d['label'] as String?) ?? 'ENTER',
          spawnThere: spawnRaw != null
              ? spawnRaw.map((e) => (e as num).toDouble()).toList()
              : [1.6, 1.6],
        ),
      );
    }

    // 6. Player Start & Authored NPC Spawns
    final rawStart = data['player_start'] as List<dynamic>?;
    if (rawStart != null && rawStart.length >= 2) {
      playerStartCoord = [
        (rawStart[0] as num).toDouble(),
        (rawStart[1] as num).toDouble(),
      ];
    }

    for (final rawSp in (data['spawn_points'] as List<dynamic>? ?? const [])) {
      final sp = rawSp as Map<String, dynamic>;
      final rawId = sp['id'] as String;
      if (rawId == 'player_start' && playerStartCoord == null) {
        playerStartCoord = [
          (sp['gx'] as num).toDouble(),
          (sp['gy'] as num).toDouble(),
        ];
      }
      if (rawId == 'player' ||
          rawId == 'player_start' ||
          rawId.startsWith('from_')) {
        continue;
      }
      npcSpawns.add(
        IsoNpcSpawn(
          rawId: rawId,
          spriteId: (sp['sprite_id'] as String?) ?? rawId,
          gx: (sp['gx'] as num).toDouble(),
          gy: (sp['gy'] as num).toDouble(),
          dir: (sp['dir'] as String?) ?? 'SE',
        ),
      );
    }

    isLoadedMap = true;
  }

  Rect visibleWorldRect({double margin = 140.0}) {
    if (!isMounted) {
      return const Rect.fromLTWH(0, 0, 1280, 720);
    }
    final camPos = game.camera.viewfinder.position;
    final zoom = math.max(0.25, game.camera.viewfinder.zoom);
    final halfW = (game.size.x / (2.0 * zoom)) + margin;
    final halfH = (game.size.y / (2.0 * zoom)) + margin;
    return Rect.fromCenter(
      center: Offset(camPos.x, camPos.y),
      width: math.max(320.0, halfW * 2.0),
      height: math.max(240.0, halfH * 2.0),
    );
  }

  IsoObjectEntry? bounceNearestEquipment(
    double gx,
    double gy, {
    required Set<String> matchingNames,
  }) {
    final obj = equipmentNear(gx, gy, matchingNames: matchingNames);
    obj?.triggerInteractBounce();
    return obj;
  }

  @override
  void update(double dt) {
    super.update(dt);
    final gx = playerFeet.x;
    final gy = playerFeet.y;
    for (final o in _occluders) {
      final behind = o.fp[2] <= gx || o.fp[3] <= gy;
      final front = o.fp[0] >= gx || o.fp[1] >= gy;
      final hides = front && !behind && o.sprite.toRect().overlaps(playerBox);
      final target = hides ? fadeAlpha : 1.0;
      if ((target - o.fade).abs() < 0.002) {
        if (o.fade != target) {
          o.fade = target;
          o.sprite.opacity = target;
        }
        continue;
      }
      o.fade += (target - o.fade) * math.min(1.0, fadeSpeed * dt);
      o.sprite.opacity = o.fade;
    }

    final view = visibleWorldRect();
    if (NetTraceAppState.instance.backgroundMotion) {
      _animTime += dt.clamp(0.0, 0.05);
      for (final o in _swayObjects) {
        if (!view.overlaps(o.worldBounds)) continue;
        final isTall = o.name == 'tree' || o.name == 'flagpole';
        final speed = isTall ? 1.7 : 1.35;
        final amp = isTall ? 0.036 : 0.024;
        o.sprite.angle = math.sin(_animTime * speed + o.phase) * amp;
      }
      for (final o in _rumbleObjects) {
        if (!view.overlaps(o.worldBounds)) continue;
        o.sprite.position.y =
            o.basePos.y + math.sin(_animTime * 28.0 + o.phase) * 0.65;
      }
    }

    for (final o in objects) {
      if (o.interactBounceSec <= 0) continue;
      o.interactBounceSec = math.max(0.0, o.interactBounceSec - dt);
      if (o.interactBounceSec == 0) {
        o.sprite.scale.setValues(1.0, 1.0);
      } else {
        final p = 1.0 - (o.interactBounceSec / 0.34);
        final delta = math.sin(p * math.pi * 2.0) * (1.0 - p) * 0.14;
        o.sprite.scale.setValues(1.0 - delta, 1.0 + delta);
      }
    }
  }

  void setPlayer(double gx, double gy, Rect box) {
    playerFeet = Vector2(gx, gy);
    playerBox = box;
  }

  Vector2 gridToWorld(double gx, double gy) =>
      Vector2(ox + (gx - gy) * 32.0, oy + (gx + gy) * 16.0);

  Vector2 worldToGrid(Vector2 p) {
    final x = (p.x - ox) / 32.0;
    final y = (p.y - oy) / 16.0;
    return Vector2((x + y) / 2.0, (y - x) / 2.0);
  }

  int priorityFor(double gx, double gy) {
    var lo = 5;
    var hi = 99990;
    for (final o in objects) {
      final behind = o.fp[2] <= gx || o.fp[3] <= gy;
      final front = o.fp[0] >= gx || o.fp[1] >= gy;
      if (behind && !front) {
        lo = math.max(lo, o.priority);
      } else if (front && !behind) {
        hi = math.min(hi, o.priority);
      }
    }
    return lo < hi ? lo + 2 : math.max(5, hi - 2);
  }

  bool blocked(double gx, double gy, {double r = 0.22}) {
    if (bounds.length >= 4) {
      if (gx - r < bounds[0] ||
          gy - r < bounds[1] ||
          gx + r > bounds[2] ||
          gy + r > bounds[3]) {
        return true;
      }
    }
    for (final s in solids) {
      if (gx + r > s[0] && gx - r < s[2] && gy + r > s[1] && gy - r < s[3]) {
        return true;
      }
    }
    return false;
  }

  IsoMapDoor? doorNear(double gx, double gy, {double margin = 0.75}) {
    IsoMapDoor? best;
    double bestDist = double.infinity;
    for (final d in doors) {
      if (d.toFolder == null) continue;
      final r = d.rect;
      final inExpanded =
          gx >= r[0] - margin &&
          gx <= r[0] + r[2] + margin &&
          gy >= r[1] - margin &&
          gy <= r[1] + r[3] + margin;
      if (inExpanded) {
        final dx = gx - d.centerX;
        final dy = gy - d.centerY;
        final dist = dx * dx + dy * dy;
        if (dist < bestDist) {
          bestDist = dist;
          best = d;
        }
      }
    }
    return best;
  }

  IsoNpcSpawn? npcNear(double gx, double gy, {double maxDist = 1.95}) {
    IsoNpcSpawn? best;
    double bestSq = maxDist * maxDist;
    for (final npc in npcSpawns) {
      final dx = gx - npc.gx;
      final dy = gy - npc.gy;
      final dSq = dx * dx + dy * dy;
      if (dSq <= bestSq) {
        bestSq = dSq;
        best = npc;
      }
    }
    return best;
  }

  IsoObjectEntry? equipmentNear(
    double gx,
    double gy, {
    required Set<String> matchingNames,
    double margin = 1.35,
  }) {
    IsoObjectEntry? best;
    double bestSq = double.infinity;
    for (final obj in objects) {
      if (!matchingNames.contains(obj.name)) continue;
      final inRange =
          gx >= obj.fp[0] - margin &&
          gx <= obj.fp[2] + margin &&
          gy >= obj.fp[1] - margin &&
          gy <= obj.fp[3] + margin;
      if (!inRange) continue;
      final dx = gx - obj.centerGx;
      final dy = gy - obj.centerGy;
      final dSq = dx * dx + dy * dy;
      if (dSq < bestSq) {
        bestSq = dSq;
        best = obj;
      }
    }
    return best;
  }
}

class _IsoTilemapComponent extends Component with HasGameReference<FlameGame> {
  _IsoTilemapComponent({
    required this.tilesImage,
    required this.cols,
    required this.gridW,
    required this.gridH,
    required this.ox,
    required this.oy,
    required this.baseColor,
    required this.cells,
    required this.mapRef,
  }) : super(priority: 0) {
    final rows = tilesImage.height ~/ 32;
    _tileSrc = List<Rect>.generate(
      cols * rows,
      (k) => Rect.fromLTWH((k % cols) * 64.0, (k ~/ cols) * 32.0, 64.0, 32.0),
      growable: false,
    );
    _basePaint = Paint()..color = baseColor;
    final p0 = Offset(ox, oy);
    final p1 = Offset(ox + gridW * 32.0, oy + gridW * 16.0);
    final p2 = Offset(ox + (gridW - gridH) * 32.0, oy + (gridW + gridH) * 16.0);
    final p3 = Offset(ox - gridH * 32.0, oy + gridH * 16.0);
    _basePath = Path()..addPolygon([p0, p1, p2, p3], true);
  }

  final Image tilesImage;
  final int cols;
  final int gridW;
  final int gridH;
  final double ox;
  final double oy;
  final Color baseColor;
  final List<int> cells;
  final IsoMapComponent mapRef;
  late final List<Rect> _tileSrc;
  late final Paint _basePaint;
  late final Path _basePath;
  final Paint _paint = FlameSpriteRegistry.pixelPaint();

  int _lastMinGx = -1;
  int _lastMaxGx = -1;
  int _lastMinGy = -1;
  int _lastMaxGy = -1;
  final List<RSTransform> _cachedTransforms = <RSTransform>[];
  final List<Rect> _cachedRects = <Rect>[];

  @override
  void render(Canvas canvas) {
    // Solid ground base prevents WebGL/Skia subpixel seams between adjacent diamonds.
    canvas.drawPath(_basePath, _basePaint);
    final vis = game.camera.visibleWorldRect;
    int minGx;
    int maxGx;
    int minGy;
    int maxGy;
    if (vis.width > 1 && vis.height > 1) {
      final tl = mapRef.worldToGrid(Vector2(vis.left, vis.top));
      final br = mapRef.worldToGrid(Vector2(vis.right, vis.bottom));
      final tr = mapRef.worldToGrid(Vector2(vis.right, vis.top));
      final bl = mapRef.worldToGrid(Vector2(vis.left, vis.bottom));
      minGx = (tl.x.floor() - 2).clamp(0, gridW - 1);
      maxGx = (br.x.ceil() + 2).clamp(0, gridW - 1);
      minGy = (tr.y.floor() - 2).clamp(0, gridH - 1);
      maxGy = (bl.y.ceil() + 2).clamp(0, gridH - 1);
    } else {
      final px = mapRef.playerFeet.x.round();
      final py = mapRef.playerFeet.y.round();
      minGx = (px - 14).clamp(0, gridW - 1);
      maxGx = (px + 14).clamp(0, gridW - 1);
      minGy = (py - 14).clamp(0, gridH - 1);
      maxGy = (py + 14).clamp(0, gridH - 1);
    }

    // Hysteresis margin of 5 extra tiles avoids rebuilding the tile batch on every step.
    if (minGx < _lastMinGx ||
        maxGx > _lastMaxGx ||
        minGy < _lastMinGy ||
        maxGy > _lastMaxGy) {
      final bufMinGx = (minGx - 5).clamp(0, gridW - 1);
      final bufMaxGx = (maxGx + 5).clamp(0, gridW - 1);
      final bufMinGy = (minGy - 5).clamp(0, gridH - 1);
      final bufMaxGy = (maxGy + 5).clamp(0, gridH - 1);
      _lastMinGx = bufMinGx;
      _lastMaxGx = bufMaxGx;
      _lastMinGy = bufMinGy;
      _lastMaxGy = bufMaxGy;
      _cachedTransforms.clear();
      _cachedRects.clear();
      for (var gy = bufMinGy; gy <= bufMaxGy; gy++) {
        final rowOff = gy * gridW;
        for (var gx = bufMinGx; gx <= bufMaxGx; gx++) {
          final k = cells[rowOff + gx];
          if (k < 0 || k >= _tileSrc.length) continue;
          _cachedTransforms.add(
            RSTransform.fromComponents(
              rotation: 0,
              scale: 1.0,
              anchorX: 0,
              anchorY: 0,
              translateX: ox + (gx - gy) * 32.0 - 32.0,
              translateY: oy + (gx + gy) * 16.0,
            ),
          );
          _cachedRects.add(_tileSrc[k]);
        }
      }
    }

    if (_cachedTransforms.isNotEmpty) {
      canvas.drawAtlas(
        tilesImage,
        _cachedTransforms,
        _cachedRects,
        null,
        null,
        null,
        _paint,
      );
    }
  }
}
