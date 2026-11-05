// NetTrace IsoMap - loads exported environmental map (campus or rooms) into Flame.
import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui';
import 'package:flame/components.dart';
import 'package:flame/game.dart';
import 'package:flutter/services.dart' show rootBundle;

class IsoObject {
  IsoObject(this.name, this.fp, this.priority, this.solid);
  final String name;
  final List<double> fp; // x0, y0, x1, y1 in grid tiles
  final int priority;
  final bool solid;
}

class IsoMap extends PositionComponent with HasGameReference<FlameGame> {
  IsoMap(this.folder); // e.g. 'rooms/it_noc_office' or 'campus'
  final String folder;
  late final Map<String, dynamic> data;
  late final double ox, oy;
  final objects = <IsoObject>[];
  final solids = <List<double>>[];
  late final List<double> bounds;

  // Visual pulses and effects
  double _time = 0;
  SpriteComponent? _lightsComponent;

  @override
  Future<void> onLoad() async {
    final rawJson = await rootBundle.loadString(
      'assets/nettrace_sprites_v3/nettrace_env/$folder/map.json',
    );
    data = jsonDecode(rawJson) as Map<String, dynamic>;

    ox = (data['origin'][0] as num).toDouble();
    oy = (data['origin'][1] as num).toDouble();
    bounds = (data['bounds'] as List).map((e) => (e as num).toDouble()).toList();
    size = Vector2(
      (data['size'][0] as num).toDouble(),
      (data['size'][1] as num).toDouble(),
    );

    // Load background, floor, walls, lights, etc.
    for (final l in data['layers']) {
      final imgPath = 'nettrace_sprites_v3/nettrace_env/$folder/${l['image']}';
      final img = await game.images.load(imgPath);
      final paint = Paint()..filterQuality = FilterQuality.none;
      if (l['blend'] == 'plus') paint.blendMode = BlendMode.plus;

      final comp = SpriteComponent(
        sprite: Sprite(img),
        priority: (l['priority'] as num).toInt(),
        paint: paint,
      );
      if (l['name'] == 'lights') {
        _lightsComponent = comp;
      }
      await add(comp);
    }

    // Load object atlas and objects (skip if objects list is empty)
    final objList = data['objects'] as List? ?? [];
    if (objList.isNotEmpty) {
      final atlasImg = await game.images.load(
        'nettrace_sprites_v3/nettrace_env/$folder/objects.png',
      );
      final op = Paint()..filterQuality = FilterQuality.none;
      for (final o in objList) {
        final a = o['atlas'] as Map<String, dynamic>;
        final objName = o['name'] as String;
        final objPriority = (o['priority'] as num).toInt();

        final sc = SpriteComponent(
          sprite: Sprite(
            atlasImg,
            srcPosition: Vector2(
              (a['x'] as num).toDouble(),
              (a['y'] as num).toDouble(),
            ),
            srcSize: Vector2(
              (a['w'] as num).toDouble(),
              (a['h'] as num).toDouble(),
            ),
          ),
          position: Vector2(
            (o['x'] as num).toDouble(),
            (o['y'] as num).toDouble(),
          ),
          size: Vector2(
            (o['w'] as num).toDouble(),
            (o['h'] as num).toDouble(),
          ),
          priority: objPriority,
          paint: op,
        );
        await add(sc);

        objects.add(
          IsoObject(
            objName,
            (o['footprint'] as List).map((e) => (e as num).toDouble()).toList(),
            objPriority,
            o['solid'] as bool,
          ),
        );
      }
    }

    // Collision boxes
    for (final r in data['collision']) {
      solids.add((r as List).map((e) => (e as num).toDouble()).toList());
    }
  }

  @override
  void update(double dt) {
    super.update(dt);
    _time += dt;

    // Ambient light pulsing animation (breathing cyberpunk ambient neon)
    if (_lightsComponent != null) {
      final pulse = 0.8 + 0.2 * math.sin(_time * 2.5);
      _lightsComponent!.paint.color = Color.fromRGBO(255, 255, 255, pulse);
    }
  }

  /// Grid tile -> position in this component's pixel space (feet of character go here).
  Vector2 gridToWorld(double gx, double gy) =>
      Vector2(ox + (gx - gy) * 32, oy + (gx + gy) * 16);

  Vector2 worldToGrid(Vector2 p) {
    final x = (p.x - ox) / 32;
    final y = (p.y - oy) / 16;
    return Vector2((x + y) / 2, (y - x) / 2);
  }

  /// Draw order for a character standing at grid coordinates (gx, gy).
  /// Accurately occludes character parts behind furniture (e.g. desk surface, chairs, racks)
  /// and draws the character on top when standing in front of them.
  int priorityFor(double gx, double gy) {
    var lo = 5;
    var hi = 1 << 28;

    for (final o in objects) {
      final fp = o.fp;
      final op = o.priority;

      // Check if character's feet are within the planar footprint of the furniture
      // or directly behind its front face.
      final isBehindOrInside = gx < fp[2] + 0.05 &&
          gy < fp[3] + 0.05 &&
          (gx >= fp[0] - 0.45 && gy >= fp[1] - 0.45);

      if (isBehindOrInside) {
        // Furniture is in front of character: furniture overlays body parts
        hi = math.min(hi, op);
      } else if (gx >= fp[2] || gy >= fp[3]) {
        // Character is in front of furniture: character renders over it
        if ((gx + gy) >= (fp[0] + fp[3]) || (gx + gy) >= (fp[2] + fp[1])) {
          lo = math.max(lo, op);
        }
      }
    }

    return lo < hi ? lo + 2 : hi - 2;
  }

  bool blocked(double gx, double gy, {double r = 0.16}) {
    if (bounds.isNotEmpty) {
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

  /// Door under the character, or null.
  Map<String, dynamic>? doorAt(double gx, double gy) {
    if (data['doors'] == null) return null;
    for (final d in data['doors']) {
      final r = d['rect'] as List;
      final rx = (r[0] as num).toDouble();
      final ry = (r[1] as num).toDouble();
      final rw = (r[2] as num).toDouble();
      final rh = (r[3] as num).toDouble();
      if (gx >= rx && gx <= rx + rw && gy >= ry && gy <= ry + rh) {
        return d as Map<String, dynamic>;
      }
    }
    return null;
  }
}

