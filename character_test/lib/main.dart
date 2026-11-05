import 'package:flame/game.dart';
import 'package:flutter/material.dart';

import 'character.dart';
import 'nettrace_map_game.dart';
import 'rpg_game.dart';

// ── Available characters ────────────────────────────────────────────────────
const _characters = [
  'aileen',
  'alfonso',
  'bea',
  'benjie',
  'cesar',
  'cora',
  'dodong',
  'elena',
  'gil',
  'grace',
  'isidro',
  'jay',
  'jessa',
  'jo',
  'lito',
  'liza',
  'marco',
  'marissa',
  'ping',
  'player',
  'rowena',
  'tomas',
  'tonyo',
  'vic',
];

// ── Flame game ───────────────────────────────────────────────────────────────
class CharacterTestGame extends FlameGame {
  CharacterTestGame({required this.characterName});

  final String characterName;
  late Character _character;

  // Current animation state exposed for the overlay UI.
  String state = 'idle';
  String dir = 'SE';

  @override
  Future<void> onLoad() async {
    // Flame defaults image prefix to 'assets/images/'.
    // Our PNGs live at assets/nettrace_sprites_v3/, so reset to 'assets/'.
    images.prefix = 'assets/';
    _character = Character(
      sheet: '$characterName.png',
      position: size / 2,
      scaleFactor: 3.0, // Enlarged for close-up sprite sheet previewing
    );
    await add(_character);
  }

  void setAnimation(String newState, String newDir) {
    state = newState;
    dir = newDir;
    _character.play(newState, newDir);
  }
}

// ── App root ─────────────────────────────────────────────────────────────────
void main() => runApp(const CharacterTestApp());

class CharacterTestApp extends StatelessWidget {
  const CharacterTestApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'NetTrace Character Test',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(),
      home: const CharacterPickerScreen(),
    );
  }
}

// ── Character picker (landing screen) ────────────────────────────────────────
class CharacterPickerScreen extends StatefulWidget {
  const CharacterPickerScreen({super.key});

  @override
  State<CharacterPickerScreen> createState() => _CharacterPickerScreenState();
}

class _CharacterPickerScreenState extends State<CharacterPickerScreen> {
  String _selected = 'marco';

  void _launch() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => GameTestScreen(characterName: _selected),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('NetTrace — Character Test')),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Pick a character to test:',
              style: TextStyle(fontSize: 16),
            ),
            const SizedBox(height: 12),
            DropdownButton<String>(
              value: _selected,
              items: _characters
                  .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                  .toList(),
              onChanged: (v) => setState(() => _selected = v!),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              icon: const Icon(Icons.play_arrow),
              label: const Text('Launch'),
              onPressed: _launch,
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              icon: const Icon(Icons.people_alt_outlined),
              label: const Text('RPG Demo (2-character interaction)'),
              onPressed: () => Navigator.of(
                context,
              ).push(MaterialPageRoute(builder: (_) => const RpgDemoScreen())),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              icon: const Icon(Icons.map_outlined),
              label: const Text('Explore Environmental Map & Rooms'),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const MapExploreScreen()),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Game test screen ──────────────────────────────────────────────────────────
class GameTestScreen extends StatefulWidget {
  const GameTestScreen({super.key, required this.characterName});
  final String characterName;

  @override
  State<GameTestScreen> createState() => _GameTestScreenState();
}

class _GameTestScreenState extends State<GameTestScreen> {
  late final CharacterTestGame _game;
  String _state = 'idle';
  String _dir = 'SE';

  @override
  void initState() {
    super.initState();
    _game = CharacterTestGame(characterName: widget.characterName);
  }

  void _apply() => _game.setAnimation(_state, _dir);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.characterName)),
      body: Column(
        children: [
          // ── Flame canvas ────────────────────────────────────────────────
          Expanded(child: GameWidget(game: _game)),
          // ── Controls ────────────────────────────────────────────────────
          Container(
            color: Colors.black87,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                // State selector
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'State',
                      style: TextStyle(color: Colors.white70, fontSize: 12),
                    ),
                    const SizedBox(height: 4),
                    ToggleButtons(
                      isSelected: [
                        'idle',
                        'walk',
                      ].map((s) => s == _state).toList(),
                      onPressed: (i) => setState(() {
                        _state = ['idle', 'walk'][i];
                        _apply();
                      }),
                      children: const [Text('Idle'), Text('Walk')],
                    ),
                  ],
                ),
                // Direction selector
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Direction',
                      style: TextStyle(color: Colors.white70, fontSize: 12),
                    ),
                    const SizedBox(height: 4),
                    ToggleButtons(
                      isSelected: [
                        'SE',
                        'SW',
                        'NE',
                        'NW',
                      ].map((d) => d == _dir).toList(),
                      onPressed: (i) => setState(() {
                        _dir = ['SE', 'SW', 'NE', 'NW'][i];
                        _apply();
                      }),
                      children: const [
                        Text('SE'),
                        Text('SW'),
                        Text('NE'),
                        Text('NW'),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── RPG Demo Screen ───────────────────────────────────────────────────────────
class RpgDemoScreen extends StatefulWidget {
  const RpgDemoScreen({super.key});

  @override
  State<RpgDemoScreen> createState() => _RpgDemoScreenState();
}

class _RpgDemoScreenState extends State<RpgDemoScreen> {
  late final RPGGame _game;

  @override
  void initState() {
    super.initState();
    _game = RPGGame(
      npcDialogue: const NpcDialogue(
        displayName: 'Engr. Marco Dela Cruz',
        sheet: 'marco',
        lines: [
          'Ah, there you are! I\'ve been waiting.\n'
              'The network has been acting strange lately.',
          'Unauthorized packets, rogue traces...\n'
              'Something — or someone — is in the system.',
          'Head to the Defense Room and use your NetTrace skills.\n'
              'Identify the threat before it\'s too late.\n'
              'And watch your back out there.',
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.black45,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text(
          'NetTrace — RPG Demo',
          style: TextStyle(color: Colors.white, fontSize: 14),
        ),
      ),
      body: GameWidget<RPGGame>(
        game: _game,
        overlayBuilderMap: {
          RPGGame.kDpad: (_, game) => DPadOverlay(game: game),
          RPGGame.kDialogue: (_, game) => DialogueOverlay(game: game),
        },
      ),
    );
  }
}

// ── Map Explore Screen (Tests Map, Collision, Character, Animations & Room Switching)
class MapExploreScreen extends StatefulWidget {
  const MapExploreScreen({super.key});

  @override
  State<MapExploreScreen> createState() => _MapExploreScreenState();
}

class _MapExploreScreenState extends State<MapExploreScreen> {
  late final NetTraceMapGame _game;
  String _currentRoom = 'open_world_campus';

  final Map<String, String> _availableRooms = {
    'open_world_campus': 'Open World Campus (NEW)',
    'campus': 'Campus Grounds (Original)',
    'rooms/it_noc_office': 'IT NOC Office',
    'rooms/it_server_room': 'IT Server Room',
    'rooms/it_computer_lab1': 'IT Computer Lab 1',
    'rooms/it_console_room': 'IT Console Room',
    'rooms/it_help_desk': 'IT Help Desk',
    'rooms/it_model_room': 'IT Model Room',
  };

  @override
  void initState() {
    super.initState();
    _game = NetTraceMapGame(initialMap: _currentRoom);
    _game.onRoomChanged = (newRoom) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _currentRoom != newRoom) {
          setState(() => _currentRoom = newRoom);
        }
      });
    };
  }

  void _onDpadInput(Vector2 dir) {
    _game.padInput = dir;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F141C),
      appBar: AppBar(
        backgroundColor: Colors.black87,
        elevation: 2,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: DropdownButtonHideUnderline(
          child: DropdownButton<String>(
            value: _availableRooms.containsKey(_currentRoom)
                ? _currentRoom
                : _availableRooms.keys.first,
            dropdownColor: const Color(0xFF1E2638),
            style: const TextStyle(
              color: Colors.cyanAccent,
              fontSize: 15,
              fontWeight: FontWeight.bold,
            ),
            icon: const Icon(Icons.arrow_drop_down, color: Colors.cyanAccent),
            items: _availableRooms.entries.map((e) {
              return DropdownMenuItem(value: e.key, child: Text(e.value));
            }).toList(),
            onChanged: (val) {
              if (val != null && val != _currentRoom) {
                setState(() => _currentRoom = val);
                _game.switchMap(val);
              }
            },
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Respawn at center',
            icon: const Icon(Icons.refresh, color: Colors.white70),
            onPressed: () => _game.switchMap(_currentRoom),
          ),
        ],
      ),
      body: Stack(
        children: [
          // ── Flame Canvas ──
          GameWidget(game: _game),

          // ── On-screen Virtual D-Pad for Mobile/Touch Testing ──
          Positioned(
            bottom: 24,
            left: 20,
            child: _MapVirtualDpad(onInput: _onDpadInput),
          ),

          // ── Mini Hint Card at Top-Right ──
          Positioned(
            top: 16,
            right: 16,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.black54,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: Colors.white24),
              ),
              child: const Text(
                'WASD / Arrows / D-pad to Walk\nWalk onto doors to switch room',
                style: TextStyle(color: Colors.white70, fontSize: 11),
                textAlign: TextAlign.right,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MapVirtualDpad extends StatefulWidget {
  const _MapVirtualDpad({required this.onInput});
  final void Function(Vector2 dir) onInput;

  @override
  State<_MapVirtualDpad> createState() => _MapVirtualDpadState();
}

class _MapVirtualDpadState extends State<_MapVirtualDpad> {
  final Set<String> _held = {};

  void _press(String dir) {
    _held.add(dir);
    _flush();
  }

  void _release(String dir) {
    _held.remove(dir);
    _flush();
  }

  void _flush() {
    double dx = 0, dy = 0;
    if (_held.contains('R')) dx += 1;
    if (_held.contains('L')) dx -= 1;
    if (_held.contains('D')) dy += 1;
    if (_held.contains('U')) dy -= 1;
    widget.onInput(Vector2(dx, dy));
  }

  Widget _btn(IconData icon, String dir) => GestureDetector(
    onTapDown: (_) => _press(dir),
    onTapUp: (_) => _release(dir),
    onTapCancel: () => _release(dir),
    child: Container(
      width: 50,
      height: 50,
      decoration: BoxDecoration(
        color: Colors.black54,
        border: Border.all(color: Colors.white30),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Icon(icon, color: Colors.cyanAccent, size: 24),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _btn(Icons.arrow_upward, 'U'),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _btn(Icons.arrow_back, 'L'),
            const SizedBox(width: 50),
            _btn(Icons.arrow_forward, 'R'),
          ],
        ),
        _btn(Icons.arrow_downward, 'D'),
      ],
    );
  }
}
