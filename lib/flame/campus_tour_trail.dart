import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'package:flame/components.dart';
import 'package:nettrace_development/campaign/campaign_controller.dart';
import 'package:nettrace_development/campaign/campus_tour.dart';
import 'package:nettrace_development/flame/iso_map_component.dart';

/// Stores the next tile toward the tour stop for each reachable tile.
class CampusTourRoute {
  CampusTourRoute(this.map, double goalX, double goalY) {
    final bounds = map.bounds;
    _width = bounds[2].ceil() + 1;
    _height = bounds[3].ceil() + 1;
    _next = Int32List(_width * _height)..fillRange(0, _width * _height, -1);
    // Sample tile centers and the crossings between them with the player's radius.
    final stride = 2 * _width;
    final blocked = Uint8List(stride * 2 * _height);
    for (final solid in map.solids) {
      final left = math.max(0, ((solid[0] - 0.22) * 2).ceil());
      final right = math.min(stride - 1, ((solid[2] + 0.22) * 2).floor());
      if (left > right) continue;
      final top = math.max(0, ((solid[1] - 0.22) * 2).ceil());
      final bottom = math.min(2 * _height - 1, ((solid[3] + 0.22) * 2).floor());
      for (var y = top; y <= bottom; y++) {
        blocked.fillRange(y * stride + left, y * stride + right + 1, 1);
      }
    }
    const radius = 0.22;
    var best = double.infinity;
    var goal = -1;
    for (var y = 0; y < _height; y++) {
      for (var x = 0; x < _width; x++) {
        final id = y * _width + x;
        if (x + .5 < bounds[0] + radius ||
            x + .5 > bounds[2] - radius ||
            y + .5 < bounds[1] + radius ||
            y + .5 > bounds[3] - radius ||
            blocked[(2 * y + 1) * stride + 2 * x + 1] != 0) {
          _next[id] = -2;
          continue;
        }
        final dx = x + .5 - goalX;
        final dy = y + .5 - goalY;
        final distance = dx * dx + dy * dy;
        if (distance < best) {
          best = distance;
          goal = id;
        }
      }
    }
    if (goal < 0) return;
    final queue = [goal];
    _next[goal] = goal;
    for (var i = 0; i < queue.length; i++) {
      final cell = queue[i];
      final x = cell % _width;
      final y = cell ~/ _width;
      final center = (2 * y + 1) * stride + 2 * x + 1;
      void visit(int neighbor, int crossing) {
        if (_next[neighbor] != -1 || blocked[crossing] != 0) return;
        _next[neighbor] = cell;
        queue.add(neighbor);
      }

      if (x > 0) visit(cell - 1, center - 1);
      if (x + 1 < _width) visit(cell + 1, center + 1);
      if (y > 0) visit(cell - _width, center - stride);
      if (y + 1 < _height) visit(cell + _width, center + stride);
    }
  }

  final IsoMapComponent map;
  late final int _width;
  late final int _height;
  late final Int32List _next;

  Iterable<(double, double)> steps(double x, double y, {int limit = 9}) sync* {
    // A player can stand beside a prop that covers the center of their tile.
    var best = double.infinity;
    var cell = -1;
    for (var row = y.floor() - 1; row <= y.floor() + 1; row++) {
      for (var col = x.floor() - 1; col <= x.floor() + 1; col++) {
        if (row < 0 || col < 0 || row >= _height || col >= _width) continue;
        final id = row * _width + col;
        final dx = col + .5 - x;
        final dy = row + .5 - y;
        final distance = dx * dx + dy * dy;
        if (_next[id] < 0 || distance >= best) continue;
        if (map.blocked(x + dx * .5, y + dy * .5)) continue;
        cell = id;
        best = distance;
      }
    }
    for (var i = 0; cell >= 0 && i < limit; i++) {
      yield (cell % _width + .5, cell ~/ _width + .5);
      if (_next[cell] == cell) break;
      cell = _next[cell];
    }
  }
}

class CampusTourTrail extends Component {
  CampusTourTrail(this.map, this.controller, this.inputLocked)
    : super(priority: 2);

  final IsoMapComponent map;
  final OroquietaCampaignController controller;
  final bool Function() inputLocked;
  CampusTourRoute? _route;
  (double, double)? _lastGoal;
  (int, int)? _lastPlayerCell;
  List<Offset> _points = const [];
  final _outline = Paint()
    ..color = const Color(0xFF173E70)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 6
    ..strokeCap = StrokeCap.round;
  final _blue = Paint()
    ..color = const Color(0xFF80D5FF)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 3
    ..strokeCap = StrokeCap.round;

  (double, double)? _tourGoal(CampusTourStop stop) {
    if (stop == CampusTourStop.ping || stop == CampusTourStop.marco) {
      final spriteId = stop == CampusTourStop.ping ? 'ping' : 'marco';
      for (final npc in map.npcSpawns) {
        if (npc.spriteId == spriteId) return (npc.gx, npc.gy);
      }
    }
    for (final door in map.doors) {
      final matches = switch (stop) {
        CampusTourStop.entrance ||
        CampusTourStop.firstFloor => door.toFolder == 'rooms/it_hall_1f',
        CampusTourStop.helpDesk => door.toFolder == 'rooms/it_help_desk',
        CampusTourStop.hall =>
          door.toFolder == 'rooms/it_hall_1f' ||
              door.toFolder == 'rooms/it_hall_2f',
        _ => false,
      };
      if (matches) return (door.centerX, door.centerY);
    }
    return null;
  }

  (double, double)? _objectiveGoal() {
    if (map.folder == 'campus') return controller.targetBuildingCampusCoord;

    final nextLesson = controller.nextLessonRoomSlug;
    if (nextLesson == map.folder.replaceFirst('rooms/', '')) return null;

    for (final door in map.doors) {
      if (controller.isObjectiveDoor(door)) {
        return (door.centerX, door.centerY);
      }
    }

    final needsRouteThroughHall =
        nextLesson != null ||
        (controller.enforceNpcQuestLoop &&
            controller.questPhase == ChapterQuestPhase.readyToTurnIn);
    if (needsRouteThroughHall) {
      for (final door in map.doors) {
        final destination = door.toFolder;
        if (destination != null &&
            (destination.split('/').last.contains('_hall_') ||
                door.label.toUpperCase().contains('ELEVATOR') ||
                door.label.toUpperCase().contains('STAIR'))) {
          return (door.centerX, door.centerY);
        }
      }
    }

    if (nextLesson == null &&
        !(controller.enforceNpcQuestLoop &&
            controller.questPhase == ChapterQuestPhase.readyToTurnIn) &&
        OroquietaCampaignController.targetRoomFoldersForChapter(
          controller.currentChapter.number,
        ).contains(map.folder)) {
      return null;
    }

    for (final door in map.doors) {
      if (door.toFolder == 'campus') return (door.centerX, door.centerY);
    }
    return null;
  }

  (double, double)? _goal() {
    final tourStop = controller.campusTourStop;
    if (tourStop != null) {
      final tourGoal = _tourGoal(tourStop);
      if (tourGoal != null) return tourGoal;
    }
    return _objectiveGoal();
  }

  (double, double)? get navigationGoal => _goal();

  @override
  void update(double dt) {
    if (!controller.guidedNavigationAvailable ||
        !controller.campusTourEnabled ||
        inputLocked() ||
        controller.currentMapFolder != map.folder) {
      _points = const [];
      _lastPlayerCell = null;
      return;
    }
    final goal = navigationGoal;
    if (goal == null) {
      _points = const [];
      _lastPlayerCell = null;
      return;
    }
    final player = (controller.playerCol, controller.playerRow);
    final cell = (player.$1.floor(), player.$2.floor());
    if (goal != _lastGoal) {
      _route = CampusTourRoute(map, goal.$1, goal.$2);
      _lastGoal = goal;
    } else if (cell == _lastPlayerCell) {
      return;
    }
    _lastPlayerCell = cell;
    _points = [
      for (final (x, y) in _route!.steps(player.$1, player.$2))
        map.gridToWorld(x, y).toOffset(),
    ];
  }

  @override
  void render(Canvas canvas) {
    for (var i = 1; i < _points.length; i++) {
      final from = _points[i - 1];
      final step = _points[i] - from;
      final forward = step / step.distance;
      final side = Offset(-forward.dy, forward.dx) * 4;
      final tip = from + step * .65;
      final tail = tip - forward * 5;
      final arrow = Path()
        ..moveTo((tail + side).dx, (tail + side).dy)
        ..lineTo(tip.dx, tip.dy)
        ..lineTo((tail - side).dx, (tail - side).dy);
      canvas.drawPath(arrow, _outline);
      canvas.drawPath(arrow, _blue);
    }
  }
}
