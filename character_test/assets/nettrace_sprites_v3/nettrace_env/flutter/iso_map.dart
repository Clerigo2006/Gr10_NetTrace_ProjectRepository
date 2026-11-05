// NetTrace IsoMap - loads one exported map (campus or a room) into Flame.
// NOTE: written without a Flutter SDK available, so it is not compiled or run. Expect small fixes.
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
  IsoMap(this.folder); // e.g. 'rooms/it_noc_office' or 'campus' (inside assets/images/)
  final String folder;
  late final Map<String, dynamic> data;
  late final double ox, oy;
  final objects = <IsoObject>[];
  final solids = <List<double>>[];
  late final List<double> bounds;

  @override
  Future<void> onLoad() async {
    data = jsonDecode(await rootBundle.loadString('assets/images/$folder/map.json'));
    ox = (data['origin'][0] as num).toDouble();
    oy = (data['origin'][1] as num).toDouble();
    bounds = (data['bounds'] as List).map((e) => (e as num).toDouble()).toList();
    size = Vector2((data['size'][0] as num).toDouble(), (data['size'][1] as num).toDouble());

    for (final l in data['layers']) {
      final img = await game.images.load('$folder/${l['image']}');
      final paint = Paint()..filterQuality = FilterQuality.none;
      if (l['blend'] == 'plus') paint.blendMode = BlendMode.plus;
      await add(SpriteComponent(sprite: Sprite(img), priority: l['priority'], paint: paint));
    }
    final atlas = await game.images.load('$folder/objects.png');
    final op = Paint()..filterQuality = FilterQuality.none;
    for (final o in data['objects']) {
      final a = o['atlas'];
      await add(SpriteComponent(
        sprite: Sprite(atlas,
            srcPosition: Vector2((a['x'] as num).toDouble(), (a['y'] as num).toDouble()),
            srcSize: Vector2((a['w'] as num).toDouble(), (a['h'] as num).toDouble())),
        position: Vector2((o['x'] as num).toDouble(), (o['y'] as num).toDouble()),
        size: Vector2((o['w'] as num).toDouble(), (o['h'] as num).toDouble()),
        priority: o['priority'],
        paint: op,
      ));
      objects.add(IsoObject(o['name'], (o['footprint'] as List).map((e) => (e as num).toDouble()).toList(),
          o['priority'], o['solid']));
    }
    for (final r in data['collision']) {
      solids.add((r as List).map((e) => (e as num).toDouble()).toList());
    }
  }

  /// Grid tile -> position in this component's pixel space (feet of a character go here).
  Vector2 gridToWorld(double gx, double gy) => Vector2(ox + (gx - gy) * 32, oy + (gx + gy) * 16);

  Vector2 worldToGrid(Vector2 p) {
    final x = (p.x - ox) / 32, y = (p.y - oy) / 16;
    return Vector2((x + y) / 2, (y - x) / 2);
  }

  /// Draw order for a character standing at (gx, gy): in front of everything behind it, behind everything in front.
  int priorityFor(double gx, double gy) {
    var lo = 5, hi = 1 << 30;
    for (final o in objects) {
      final behind = o.fp[2] <= gx || o.fp[3] <= gy; // object is behind the character
      final front = o.fp[0] >= gx || o.fp[1] >= gy; // object is in front of the character
      if (behind && !front) {
        lo = math.max(lo, o.priority);
      } else if (front && !behind) {
        hi = math.min(hi, o.priority);
      }
    }
    return lo < hi ? lo + 2 : hi - 2;
  }

  bool blocked(double gx, double gy, {double r = 0.22}) {
    if (gx - r < bounds[0] || gy - r < bounds[1] || gx + r > bounds[2] || gy + r > bounds[3]) return true;
    for (final s in solids) {
      if (gx + r > s[0] && gx - r < s[2] && gy + r > s[1] && gy - r < s[3]) return true;
    }
    return false;
  }

  /// Door under the character, or null. Keys: rect [x,y,w,h], to (map folder or null), spawn_there [gx,gy].
  Map<String, dynamic>? doorAt(double gx, double gy) {
    for (final d in data['doors']) {
      final r = d['rect'] as List;
      if (gx >= r[0] && gx <= r[0] + r[2] && gy >= r[1] && gy <= r[1] + r[3]) return d;
    }
    return null;
  }
}
