import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'character.dart';
import 'iso_map.dart';

class MapPlayer extends Character {
  MapPlayer({required super.sheet, required super.position});

  double gx = 0;
  double gy = 0;
  String dir = 'SE';
}

class NetTraceMapGame extends FlameGame with KeyboardEvents {
  NetTraceMapGame({this.initialMap = 'rooms/it_noc_office'});

  final String initialMap;
  String currentMapFolder = '';

  IsoMap? map;
  MapPlayer? player;
  final keys = <LogicalKeyboardKey>{};

  // Virtual d-pad input for mobile / touch controls
  Vector2 padInput = Vector2.zero();

  static const double speed = 3.2; // tiles per second
  bool isTransitioning = false;

  // Callback to update parent Flutter UI when room changes
  void Function(String newRoom)? onRoomChanged;

  @override
  Color backgroundColor() => const Color(0xFF0F141C);

  @override
  Future<void> onLoad() async {
    images.prefix = 'assets/';
    await switchMap(initialMap);
  }

  Future<void> switchMap(String folder, {List<double>? spawnCoords, String? spawnDir}) async {
    if (isTransitioning) return;
    isTransitioning = true;
    currentMapFolder = folder;
    onRoomChanged?.call(folder);

    // Remove existing map/components cleanly
    world.removeAll(world.children);

    final newMap = IsoMap(folder);
    await world.add(newMap);
    map = newMap;

    // Determine spawn position
    double startGx = 2.0;
    double startGy = 2.0;
    String startDir = 'SE';

    if (spawnCoords != null && spawnCoords.length >= 2) {
      startGx = spawnCoords[0];
      startGy = spawnCoords[1];
    } else if (newMap.data['spawn_points'] != null) {
      final spList = newMap.data['spawn_points'] as List;
      final sp = spList.firstWhere(
        (s) => s['id'] == 'player_start' || s['id'] == 'player',
        orElse: () => spList.isNotEmpty ? spList[0] : null,
      );
      if (sp != null) {
        startGx = (sp['gx'] as num).toDouble();
        startGy = (sp['gy'] as num).toDouble();
        if (sp['dir'] != null) startDir = sp['dir'] as String;
      }
    }
    if (spawnDir != null) startDir = spawnDir;

    // Recreate/re-add player into world
    final p = MapPlayer(
      sheet: 'player.png',
      position: newMap.gridToWorld(startGx, startGy),
    );
    p.gx = startGx;
    p.gy = startGy;
    p.dir = startDir;

    // Add player directly as a child of map so that it participates in the exact
    // same priority queue as furniture components (desks, chairs, cabinets, racks, PCs).
    await newMap.add(p);
    player = p;

    // Setup camera centered tightly on player with crisp pixel zoom
    camera.viewfinder.zoom = (folder == 'campus' || folder == 'open_world_campus') ? 1.0 : 2.5;
    camera.follow(p, snap: true);

    isTransitioning = false;
  }

  @override
  KeyEventResult onKeyEvent(KeyEvent event, Set<LogicalKeyboardKey> keysPressed) {
    keys.clear();
    keys.addAll(keysPressed);
    return KeyEventResult.handled;
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (map == null || player == null || isTransitioning) return;

    double sx = 0, sy = 0;
    if (keys.contains(LogicalKeyboardKey.arrowUp) || keys.contains(LogicalKeyboardKey.keyW)) {
      sy -= 1;
    }
    if (keys.contains(LogicalKeyboardKey.arrowDown) || keys.contains(LogicalKeyboardKey.keyS)) {
      sy += 1;
    }
    if (keys.contains(LogicalKeyboardKey.arrowLeft) || keys.contains(LogicalKeyboardKey.keyA)) {
      sx -= 1;
    }
    if (keys.contains(LogicalKeyboardKey.arrowRight) || keys.contains(LogicalKeyboardKey.keyD)) {
      sx += 1;
    }

    // Add D-pad input
    sx += padInput.x;
    sy += padInput.y;

    final moving = sx != 0 || sy != 0;

    if (moving) {
      // Screen directions -> isometric grid axes
      // Isometric projection:
      // screen X = (gx - gy) * 32
      // screen Y = (gx + gy) * 16
      final norm = Vector2(sx, sy).normalized();
      final dgx = (norm.x + norm.y) * 0.5 * speed * dt;
      final dgy = (norm.y - norm.x) * 0.5 * speed * dt;

      final curMap = map!;
      if (!curMap.blocked(player!.gx + dgx, player!.gy)) {
        player!.gx += dgx;
      }
      if (!curMap.blocked(player!.gx, player!.gy + dgy)) {
        player!.gy += dgy;
      }

      // Determine animation direction matching screen movement
      String newDir;
      if (norm.x > 0 && norm.y == 0) {
        newDir = 'SE';
      } else if (norm.x < 0 && norm.y == 0) {
        newDir = 'SW';
      } else if (norm.x == 0 && norm.y > 0) {
        newDir = player!.dir.endsWith('W') ? 'SW' : 'SE';
      } else if (norm.x == 0 && norm.y < 0) {
        newDir = player!.dir.endsWith('W') ? 'NW' : 'NE';
      } else if (norm.y > 0) {
        newDir = norm.x > 0 ? 'SE' : 'SW';
      } else {
        newDir = norm.x > 0 ? 'NE' : 'NW';
      }

      player!.dir = newDir;
      player!.play('walk', player!.dir);

      // Check door triggers for automatic map switching
      final door = curMap.doorAt(player!.gx, player!.gy);
      if (door != null && door['to'] != null) {
        final toMap = door['to'] as String;
        List<double>? spawnThere;
        if (door['spawn_there'] != null) {
          spawnThere = (door['spawn_there'] as List)
              .map((e) => (e as num).toDouble())
              .toList();
        }
        switchMap(toMap, spawnCoords: spawnThere);
        return;
      }
    } else {
      player!.play('idle', player!.dir);
    }

    // Sync world position & priority ordering with map
    player!.position = map!.gridToWorld(player!.gx, player!.gy);
    player!.priority = map!.priorityFor(player!.gx, player!.gy);
  }
}
