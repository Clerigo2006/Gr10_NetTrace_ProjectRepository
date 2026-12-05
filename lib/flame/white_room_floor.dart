import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flame/game.dart';
import 'package:flutter/painting.dart' show TextPainter, TextSpan, TextStyle;
import 'package:nettrace_development/campaign/white_room_tutorial.dart';
import 'package:nettrace_development/flame/iso_map_component.dart';

class WhiteRoomFloor extends Component with HasGameReference<FlameGame> {
  WhiteRoomFloor(this.map);

  final IsoMapComponent map;
  final Paint _base = Paint()..color = const Color(0xFFF8FBFE);
  final Paint _grid = Paint()
    ..color = const Color(0xFFCFE0EB)
    ..strokeWidth = 1;
  final Paint _barrier = Paint()
    ..color = const Color(0xFF4C899F)
    ..strokeWidth = 2;

  @override
  void render(Canvas canvas) {
    final view = game.camera.visibleWorldRect.inflate(64);
    if (view.isEmpty) return;
    canvas.drawRect(view, _base);

    final tl = map.worldToGrid(Vector2(view.left, view.top));
    final tr = map.worldToGrid(Vector2(view.right, view.top));
    final bl = map.worldToGrid(Vector2(view.left, view.bottom));
    final br = map.worldToGrid(Vector2(view.right, view.bottom));
    for (var gx = tl.x.floor(); gx <= br.x.ceil(); gx++) {
      canvas.drawLine(
        _point(gx.toDouble(), tr.y),
        _point(gx.toDouble(), bl.y),
        _grid,
      );
    }
    for (var gy = tr.y.floor(); gy <= bl.y.ceil(); gy++) {
      canvas.drawLine(
        _point(tl.x, gy.toDouble()),
        _point(br.x, gy.toDouble()),
        _grid,
      );
    }

    final b = map.bounds;
    final corners = [
      _point(b[0], b[1]),
      _point(b[2], b[1]),
      _point(b[2], b[3]),
      _point(b[0], b[3]),
    ];
    for (var i = 0; i < corners.length; i++) {
      final start = corners[i];
      final end = corners[(i + 1) % corners.length];
      final count = ((end - start).distance / 18).round();
      for (var dash = 0; dash < count; dash++) {
        canvas.drawLine(
          Offset.lerp(start, end, dash / count)!,
          Offset.lerp(start, end, (dash + 0.65) / count)!,
          _barrier,
        );
      }
    }
  }

  Offset _point(double gx, double gy) => map.gridToWorld(gx, gy).toOffset();
}

class WhiteRoomWaypoint extends Component with HasGameReference<FlameGame> {
  WhiteRoomWaypoint(this.map, this.currentStep) : super(priority: 99995);

  final IsoMapComponent map;
  final WhiteRoomStep Function() currentStep;
  final Paint _fill = Paint()..color = const Color(0xFF1E40AF);
  final Paint _ring = Paint()
    ..color = const Color(0xFF1D4ED8)
    ..strokeWidth = 2.5
    ..style = PaintingStyle.stroke;
  final Map<String, TextPainter> _labels = {};

  @override
  void render(Canvas canvas) {
    final (target, label, lift) = switch (currentStep()) {
      WhiteRoomStep.move => (
        map.gridToWorld(
          WhiteRoomStep.movementTarget.$1,
          WhiteRoomStep.movementTarget.$2,
        ),
        'Move here',
        36.0,
      ),
      WhiteRoomStep.meet => (null, '', 0.0),
      WhiteRoomStep.supplies => (
        _equipmentPoint('cabinet'),
        'Supply Cabinet',
        88.0,
      ),
      WhiteRoomStep.link ||
      WhiteRoomStep.address ||
      WhiteRoomStep.test => (_equipmentPoint('rack'), 'Practice Rack', 128.0),
      WhiteRoomStep.exit => (
        map.gridToWorld(map.doors.first.centerX, map.doors.first.centerY),
        'Main Gate',
        42.0,
      ),
    };
    if (target == null) return;
    final feet = target.toOffset();
    canvas.drawOval(
      Rect.fromCenter(center: feet, width: 41, height: 21),
      _ring,
    );

    final text = _labels.putIfAbsent(
      label,
      () => TextPainter(
        text: TextSpan(
          text: label,
          style: const TextStyle(color: Color(0xFFFFFFFF), fontSize: 12),
        ),
        textDirection: TextDirection.ltr,
      )..layout(),
    );
    final view = game.camera.visibleWorldRect;
    final safe = view.deflate(16 + text.width / 2);
    final anchor = feet.translate(0, -lift);
    final labelPos = safe.isEmpty
        ? anchor
        : Offset(
            anchor.dx.clamp(safe.left, safe.right),
            anchor.dy.clamp(safe.top, safe.bottom),
          );
    final delta = anchor - labelPos;
    final box = Rect.fromCenter(
      center: labelPos,
      width: text.width + 16,
      height: 23,
    );
    final angle = delta.distanceSquared > 1 ? delta.direction : math.pi / 2;
    final direction = Offset.fromDirection(angle);
    final edge = math.min(
      box.width / 2 / direction.dx.abs(),
      box.height / 2 / direction.dy.abs(),
    );
    final base = labelPos + direction * (edge - 1);
    final wing = Offset.fromDirection(angle + math.pi / 2, 5);
    canvas.drawPath(
      Path()
        ..addPolygon([base + wing, base - wing, base + direction * 8], true),
      _fill,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(box, const Radius.circular(4)),
      _fill,
    );
    text.paint(canvas, labelPos - Offset(text.width / 2, text.height / 2));
  }

  Vector2? _equipmentPoint(String name) {
    for (final object in map.objects) {
      if (object.name == name) {
        return map.gridToWorld(object.centerGx, object.centerGy + 0.55);
      }
    }
    return null;
  }

  @override
  void onRemove() {
    for (final label in _labels.values) {
      label.dispose();
    }
    _labels.clear();
    super.onRemove();
  }
}
