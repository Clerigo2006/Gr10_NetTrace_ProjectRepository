// // Example: load a room, add the player from a character sheet, walk with arrow keys / WASD.
// // Not compiled here (no Flutter SDK in my workspace) - treat as a starting point.
// import 'package:flame/components.dart';
// import 'package:flame/game.dart';
// import 'package:flutter/material.dart';
// import 'package:flutter/services.dart';
// import 'iso_map.dart';

// const frameW = 48.0, frameH = 72.0;

// class Player extends SpriteAnimationComponent {
//   Player(this.sheet) : super(size: Vector2(frameW, frameH), anchor: const Anchor(0.5, 66 / 72));
//   final String sheet;
//   double gx = 0, gy = 0;
//   String dir = 'SE';
//   late final Map<String, SpriteAnimation> anims;
//   static const dirs = ['SE', 'SW', 'NE', 'NW'];

//   Future<void> load(Game game) async {
//     final image = await (game as FlameGame).images.load(sheet);
//     SpriteAnimation make(int row, int first, int count, double step) => SpriteAnimation.fromFrameData(
//         image, SpriteAnimationData.range(start: row * 8 + first, end: row * 8 + first + count - 1, amount: 32,
//             amountPerRow: 8, stepTimes: List.filled(count, step), textureSize: Vector2(frameW, frameH)));
//     anims = {for (var r = 0; r < 4; r++) ...{'idle_${dirs[r]}': make(r, 0, 2, .7), 'walk_${dirs[r]}': make(r, 2, 6, .11)}};
//     animation = anims['idle_SE'];
//     paint = Paint()..filterQuality = FilterQuality.none;
//   }
// }

// class NetTraceGame extends FlameGame with KeyboardEvents {
//   late IsoMap map;
//   late Player player;
//   final keys = <LogicalKeyboardKey>{};
//   static const speed = 3.0; // tiles per second

//   @override
//   Future<void> onLoad() async {
//     await _loadMap('rooms/it_noc_office');
//   }

//   Future<void> _loadMap(String folder, {List? at}) async {
//     if (children.contains(world)) {} // keep simple: rebuild world children
//     world.removeAll(world.children);
//     map = IsoMap(folder);
//     await world.add(map);
//     player = Player('characters/player.png'); // put your sheet in assets/images/characters/
//     await player.load(this);
//     final sp = (map.data['spawn_points'] as List).firstWhere((s) => s['id'] == 'player_start', orElse: () => map.data['spawn_points'][0]);
//     player.gx = at != null ? at[0] : (sp['gx'] as num).toDouble();
//     player.gy = at != null ? at[1] : (sp['gy'] as num).toDouble();
//     await map.add(player);
//     camera.follow(player);
//     camera.viewfinder.zoom = 1.4;
//   }

//   @override
//   KeyEventResult onKeyEvent(KeyEvent event, Set<LogicalKeyboardKey> pressed) {
//     keys..clear()..addAll(pressed);
//     return KeyEventResult.handled;
//   }

//   @override
//   void update(double dt) {
//     super.update(dt);
//     // screen directions -> grid axes (iso): up = (-1,-1), down = (1,1), left = (-1,1), right = (1,-1)
//     double sx = 0, sy = 0;
//     if (keys.contains(LogicalKeyboardKey.arrowUp) || keys.contains(LogicalKeyboardKey.keyW)) sy -= 1;
//     if (keys.contains(LogicalKeyboardKey.arrowDown) || keys.contains(LogicalKeyboardKey.keyS)) sy += 1;
//     if (keys.contains(LogicalKeyboardKey.arrowLeft) || keys.contains(LogicalKeyboardKey.keyA)) sx -= 1;
//     if (keys.contains(LogicalKeyboardKey.arrowRight) || keys.contains(LogicalKeyboardKey.keyD)) sx += 1;
//     final moving = sx != 0 || sy != 0;
//     if (moving) {
//       final dgx = (sx + sy) * .5 * speed * dt, dgy = (sy - sx) * .5 * speed * dt;
//       if (!map.blocked(player.gx + dgx, player.gy)) player.gx += dgx;
//       if (!map.blocked(player.gx, player.gy + dgy)) player.gy += dgy;
//       player.current = null;
//       player.dir = sy > 0 ? (sx < 0 ? 'SW' : 'SE') : (sy < 0 ? (sx > 0 ? 'NE' : 'NW') : (sx > 0 ? 'NE' : 'SW'));
//       player.animation = player.anims['walk_${player.dir}'];
//     } else {
//       player.animation = player.anims['idle_${player.dir}'];
//     }
//     player.position = map.gridToWorld(player.gx, player.gy);
//     player.priority = map.priorityFor(player.gx, player.gy);
//     final d = map.doorAt(player.gx, player.gy);
//     if (d != null && d['to'] != null && moving) {
//       final to = d['to'] == 'campus' ? 'campus' : d['to'] as String;
//       _loadMap(to, at: d['spawn_there']);
//     }
//   }
// }

// void main() => runApp(GameWidget(game: NetTraceGame()));
