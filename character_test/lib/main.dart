import 'package:flame/game.dart';
import 'package:flutter/material.dart';

import 'character.dart';
import 'rpg_game.dart';

// ── Available characters ────────────────────────────────────────────────────
const _characters = [
  'aileen', 'alfonso', 'bea', 'benjie', 'cesar', 'cora',
  'dodong', 'elena', 'gil', 'grace', 'isidro', 'jay',
  'jessa', 'jo', 'lito', 'liza', 'marco', 'marissa',
  'ping', 'player', 'rowena', 'tomas', 'tonyo', 'vic',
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
            const Text('Pick a character to test:', style: TextStyle(fontSize: 16)),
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
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const RpgDemoScreen()),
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
          Expanded(
            child: GameWidget(game: _game),
          ),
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
                    const Text('State', style: TextStyle(color: Colors.white70, fontSize: 12)),
                    const SizedBox(height: 4),
                    ToggleButtons(
                      isSelected: ['idle', 'walk'].map((s) => s == _state).toList(),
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
                    const Text('Direction', style: TextStyle(color: Colors.white70, fontSize: 12)),
                    const SizedBox(height: 4),
                    ToggleButtons(
                      isSelected: ['SE', 'SW', 'NE', 'NW'].map((d) => d == _dir).toList(),
                      onPressed: (i) => setState(() {
                        _dir = ['SE', 'SW', 'NE', 'NW'][i];
                        _apply();
                      }),
                      children: const [Text('SE'), Text('SW'), Text('NE'), Text('NW')],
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
