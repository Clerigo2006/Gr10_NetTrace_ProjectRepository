import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/experimental.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'character.dart';

// ─── Constants ────────────────────────────────────────────────────────────────
const double _kSpeed      = 120.0;
const double _kTalkRadius = 160.0;

// ─── Isometric tile grid background ──────────────────────────────────────────
class IsometricTileMapComponent extends Component {
  IsometricTileMapComponent({
    required this.cols,
    required this.rows,
    required this.tileWidth,
    required this.tileHeight,
  });

  final int cols;
  final int rows;
  final double tileWidth;
  final double tileHeight;

  final Paint _fillPaint1 = Paint()..color = const Color(0xFF335833);
  final Paint _fillPaint2 = Paint()..color = const Color(0xFF3D673D);
  final Paint _gridPaint  = Paint()
    ..color = const Color(0x33000000)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.0;

  @override
  void render(Canvas canvas) {
    final halfW = tileWidth / 2;
    final halfH = tileHeight / 2;
    final path = Path();

    for (int y = 0; y < rows; y++) {
      for (int x = 0; x < cols; x++) {
        // Isometric diamond center
        final cx = (x - y) * halfW + (rows * halfW);
        final cy = (x + y) * halfH + 40.0;

        path.reset();
        path.moveTo(cx, cy - halfH);
        path.lineTo(cx + halfW, cy);
        path.lineTo(cx, cy + halfH);
        path.lineTo(cx - halfW, cy);
        path.close();

        final isEven = (x + y) % 2 == 0;
        canvas.drawPath(path, isEven ? _fillPaint1 : _fillPaint2);
        canvas.drawPath(path, _gridPaint);
      }
    }
  }
}

// ─── Data model ───────────────────────────────────────────────────────────────
class NpcDialogue {
  const NpcDialogue({
    required this.displayName,
    required this.sheet,   // PNG filename without extension, e.g. 'marco'
    required this.lines,
  });
  final String displayName;
  final String sheet;
  final List<String> lines;
}

// ─── Floating "Talk" hint (shown above NPC when player is near) ───────────────
class _HintLabel extends TextComponent {
  bool shown = false;

  _HintLabel()
      : super(
          text: '💬  [E] Talk',
          textRenderer: TextPaint(
            style: const TextStyle(
              color: Colors.yellowAccent,
              fontSize: 11,
              fontWeight: FontWeight.bold,
              shadows: [Shadow(blurRadius: 6, color: Colors.black)],
            ),
          ),
          anchor: Anchor.bottomCenter,
        );

  @override
  void render(Canvas canvas) {
    if (!shown) return;
    super.render(canvas);
  }
}

// ─── Player character (WASD / arrows + on-screen D-pad) ──────────────────────
class PlayerCharacter extends Character with KeyboardHandler {
  PlayerCharacter({required super.position}) : super(sheet: 'player.png');

  String _dir    = 'SE';
  bool   _moving = false;

  // Keyboard input accumulated in onKeyEvent.
  Vector2 _keyInput = Vector2.zero();

  // Set externally by DPadOverlay.
  Vector2 padInput = Vector2.zero();

  @override
  bool onKeyEvent(KeyEvent event, Set<LogicalKeyboardKey> keysPressed) {
    double dx = 0, dy = 0;
    if (keysPressed.contains(LogicalKeyboardKey.arrowRight) ||
        keysPressed.contains(LogicalKeyboardKey.keyD)) {
      dx += 1;
    }
    if (keysPressed.contains(LogicalKeyboardKey.arrowLeft) ||
        keysPressed.contains(LogicalKeyboardKey.keyA)) {
      dx -= 1;
    }
    if (keysPressed.contains(LogicalKeyboardKey.arrowDown) ||
        keysPressed.contains(LogicalKeyboardKey.keyS)) {
      dy += 1;
    }
    if (keysPressed.contains(LogicalKeyboardKey.arrowUp) ||
        keysPressed.contains(LogicalKeyboardKey.keyW)) {
      dy -= 1;
    }
    _keyInput = Vector2(dx, dy);
    return true;
  }

  @override
  void update(double dt) {
    super.update(dt);
    final rpg = game as RPGGame;

    final raw = _keyInput + padInput;
    if (rpg.dialogueActive || raw.length2 == 0) {
      if (_moving) {
        _moving = false;
        play('idle', _dir);
      }
      return;
    }

    final v = raw.normalized();
    final newDir = _dirFrom(v.x, v.y, _dir);
    position += v * _kSpeed * dt;

    if (!_moving || newDir != _dir) {
      _dir = newDir;
      _moving = true;
      play('walk', _dir);
    }

    // Keep inside world bounds.
    position.clamp(Vector2.zero(), rpg.worldSize - size);
    priority = position.y.toInt();
  }

  static String _dirFrom(double dx, double dy, String currentDir) {
    // Pure horizontal movements (A/D or left/right)
    if (dx > 0 && dy == 0) return 'SE'; // Moving right: front-right
    if (dx < 0 && dy == 0) return 'SW'; // Moving left: front-left

    // Pure vertical movements (W/S or up/down)
    if (dx == 0 && dy > 0) {
      // Moving down: front-facing, preserve horizontal bias
      return currentDir.endsWith('W') ? 'SW' : 'SE';
    }
    if (dx == 0 && dy < 0) {
      // Moving up: back-facing, preserve horizontal bias
      return currentDir.endsWith('W') ? 'NW' : 'NE';
    }

    // Diagonal movements
    if (dy > 0) {
      return dx > 0 ? 'SE' : 'SW';
    } else {
      return dx > 0 ? 'NE' : 'NW';
    }
  }
}

// ─── NPC character (idle; shows hint when player is nearby) ──────────────────
class NpcCharacter extends Character {
  NpcCharacter({required super.position, required this.dialogue})
      : super(sheet: '${dialogue.sheet}.png');

  final NpcDialogue dialogue;
  late final _HintLabel _hint;

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    _hint = _HintLabel()..position = Vector2(size.x / 2, -6);
    add(_hint);
    priority = position.y.toInt();
  }

  @override
  void update(double dt) {
    super.update(dt);
    final rpg = game as RPGGame;
    _hint.shown = !rpg.dialogueActive &&
        position.distanceTo(rpg.player.position) < _kTalkRadius;
  }
}

// ─── RPG Game ─────────────────────────────────────────────────────────────────
class RPGGame extends FlameGame with KeyboardEvents {
  RPGGame({required this.npcDialogue});

  static const kDialogue = 'dialogue';
  static const kDpad     = 'dpad';

  final NpcDialogue npcDialogue;

  late final PlayerCharacter player;
  late final NpcCharacter    npc;
  bool dialogueActive = false;

  final worldSize = Vector2(920, 680);

  @override
  Color backgroundColor() => const Color(0xFF3c5e3c);

  @override
  Future<void> onLoad() async {
    images.prefix = 'assets/';

    // Grass background with true isometric diamond tiles.
    await world.add(RectangleComponent(
      size: worldSize,
      paint: Paint()..color = const Color(0xFF284828),
    ));

    await world.add(IsometricTileMapComponent(
      cols: 14,
      rows: 14,
      tileWidth: 96,
      tileHeight: 48,
    ));

    player = PlayerCharacter(position: Vector2(160, 340));
    npc    = NpcCharacter(position: Vector2(660, 340), dialogue: npcDialogue);
    await world.addAll([player, npc]);

    camera.viewfinder.zoom = 2.0;
    camera.follow(player, snap: true);
    camera.setBounds(
      Rectangle.fromLTWH(0, 0, worldSize.x, worldSize.y),
    );
    overlays.add(kDpad);
  }

  void tryTalk() {
    if (dialogueActive) return;
    if (player.position.distanceTo(npc.position) < _kTalkRadius) {
      dialogueActive = true;
      overlays.add(kDialogue);
    }
  }

  void endDialogue() {
    dialogueActive = false;
    overlays.remove(kDialogue);
  }

  @override
  KeyEventResult onKeyEvent(
      KeyEvent event, Set<LogicalKeyboardKey> keysPressed) {
    if (event is KeyDownEvent) {
      if (event.logicalKey == LogicalKeyboardKey.keyE) tryTalk();
      if (event.logicalKey == LogicalKeyboardKey.escape && dialogueActive) {
        endDialogue();
      }
    }
    // Let super propagate to KeyboardHandler children (PlayerCharacter).
    return super.onKeyEvent(event, keysPressed);
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
//  Flutter overlay widgets
// ═══════════════════════════════════════════════════════════════════════════════

// ─── Dialogue box ─────────────────────────────────────────────────────────────
class DialogueOverlay extends StatefulWidget {
  const DialogueOverlay({super.key, required this.game});
  final RPGGame game;

  @override
  State<DialogueOverlay> createState() => _DialogueOverlayState();
}

class _DialogueOverlayState extends State<DialogueOverlay> {
  int _idx = 0;

  List<String> get _lines => widget.game.npcDialogue.lines;

  void _next() {
    if (_idx < _lines.length - 1) {
      setState(() => _idx++);
    } else {
      widget.game.endDialogue();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.bottomCenter,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: Container(
            decoration: BoxDecoration(
              color: const Color(0xF01a1a2e),
              border: Border.all(color: const Color(0xFFd4af37), width: 2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Name banner
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: const BoxDecoration(
                    color: Color(0xFFd4af37),
                    borderRadius:
                        BorderRadius.vertical(top: Radius.circular(10)),
                  ),
                  child: Text(
                    widget.game.npcDialogue.displayName,
                    style: const TextStyle(
                      color: Color(0xFF1a1a2e),
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                ),
                // Dialogue text
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
                  child: Text(
                    _lines[_idx],
                    style: const TextStyle(
                        color: Colors.white, fontSize: 14, height: 1.6),
                  ),
                ),
                // Footer: progress + buttons
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 12, 12),
                  child: Row(
                    children: [
                      Text(
                        '${_idx + 1} / ${_lines.length}',
                        style: const TextStyle(
                            color: Colors.white38, fontSize: 12),
                      ),
                      const Spacer(),
                      TextButton(
                        onPressed: widget.game.endDialogue,
                        child: const Text('Close',
                            style: TextStyle(color: Colors.white54)),
                      ),
                      const SizedBox(width: 6),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFd4af37),
                          foregroundColor: const Color(0xFF1a1a2e),
                        ),
                        onPressed: _next,
                        child: Text(
                          _idx < _lines.length - 1 ? 'Next ▶' : 'Done ✓',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ─── On-screen D-pad + Talk button ───────────────────────────────────────────
class DPadOverlay extends StatefulWidget {
  const DPadOverlay({super.key, required this.game});
  final RPGGame game;

  @override
  State<DPadOverlay> createState() => _DPadOverlayState();
}

class _DPadOverlayState extends State<DPadOverlay> {
  final Set<String> _held = {};

  void _press(String d)   { _held.add(d);    _flush(); }
  void _release(String d) { _held.remove(d); _flush(); }

  void _flush() {
    double dx = 0, dy = 0;
    if (_held.contains('R')) dx += 1;
    if (_held.contains('L')) dx -= 1;
    if (_held.contains('D')) dy += 1;
    if (_held.contains('U')) dy -= 1;
    widget.game.player.padInput = Vector2(dx, dy);
  }

  Widget _btn(IconData icon, String dir) => GestureDetector(
        onTapDown:   (_) => _press(dir),
        onTapUp:     (_) => _release(dir),
        onTapCancel: ()  => _release(dir),
        child: Container(
          width: 52, height: 52,
          decoration: BoxDecoration(
            color: Colors.black45,
            border: Border.all(color: Colors.white24),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: Colors.white70, size: 26),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // ── D-pad (bottom-left) ────────────────────────────────────────
        Positioned(
          bottom: 20, left: 20,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _btn(Icons.arrow_upward,   'U'),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _btn(Icons.arrow_back,    'L'),
                  const SizedBox(width: 52),
                  _btn(Icons.arrow_forward, 'R'),
                ],
              ),
              _btn(Icons.arrow_downward, 'D'),
            ],
          ),
        ),
        // ── Talk button (bottom-right) ─────────────────────────────────
        Positioned(
          bottom: 24, right: 20,
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.black54,
              foregroundColor: Colors.white,
              side: const BorderSide(color: Colors.white24),
            ),
            onPressed: widget.game.tryTalk,
            icon: const Icon(Icons.chat_bubble_outline, size: 18),
            label: const Text('Talk'),
          ),
        ),
      ],
    );
  }
}

