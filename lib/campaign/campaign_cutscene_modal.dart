import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:nettrace_development/campaign/campaign_story_data.dart';
import 'package:nettrace_development/campaign/hud_pixel_widgets.dart';
import 'package:nettrace_development/services/game_audio_service.dart';
import 'package:nettrace_development/widget/cyber_button.dart';
import 'package:nettrace_development/widget/game_transitions.dart';
import 'package:nettrace_development/widget/game_pressable.dart';

/// Displays a full-screen 60 FPS pixel-art cutscene with grounded animated characters.
Future<void> showCampaignCutsceneModal({
  required BuildContext context,
  required CutsceneSpec cutscene,
}) async {
  if (cutscene.frames.isEmpty) return;
  final audio = GameAudioService.instance;
  final previousScene = audio.musicScene;
  audio.setMusicScene(GameMusicScene.forCutscene(cutscene.id));
  try {
    await showGameOverlay<void>(
      context: context,
      barrierLabel: 'Cutscene',
      barrierColor: Colors.black,
      duration: const Duration(milliseconds: 240),
      builder: (_) => Material(
        color: Colors.black,
        child: _FullScreenCutsceneView(cutscene: cutscene),
      ),
    );
  } finally {
    audio.setMusicScene(previousScene);
  }
}

class _FullScreenCutsceneView extends StatefulWidget {
  const _FullScreenCutsceneView({required this.cutscene});

  final CutsceneSpec cutscene;

  @override
  State<_FullScreenCutsceneView> createState() =>
      _FullScreenCutsceneViewState();
}

class _FullScreenCutsceneViewState extends State<_FullScreenCutsceneView>
    with TickerProviderStateMixin {
  static const Duration _beatDuration = Duration(milliseconds: 6500);

  late final AnimationController _sceneCtrl;
  late final AnimationController _fxCtrl;

  final Map<String, ui.Image> _sprites = {};

  int _index = 0;
  bool _paused = false;
  bool _captionFull = false;
  bool _disposed = false;

  @override
  void initState() {
    super.initState();
    _sceneCtrl = AnimationController(vsync: this, duration: _beatDuration)
      ..addStatusListener(_onSceneStatus);
    _fxCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 4000),
    )..repeat();
    _sceneCtrl.forward(from: 0.0);
    _preloadSceneSprites();
  }

  Future<void> _preloadSceneSprites() async {
    final ids = <String>{};
    for (final frame in widget.cutscene.frames) {
      for (final actor in _CutsceneActor.actorsForScene(frame.sceneKey)) {
        ids.add(actor.spriteId);
      }
    }

    for (final id in ids) {
      if (_disposed) return;
      try {
        final data = await rootBundle.load('assets/images/characters/$id.png');
        final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
        final frameInfo = await codec.getNextFrame();
        codec.dispose();
        if (_disposed || !mounted) {
          frameInfo.image.dispose();
          return;
        }
        _sprites[id] = frameInfo.image;
      } catch (_) {
        // Ignore missing test assets.
      }
    }
    if (mounted && !_disposed) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _sceneCtrl.removeStatusListener(_onSceneStatus);
    _sceneCtrl.dispose();
    _fxCtrl.dispose();
    for (final img in _sprites.values) {
      img.dispose();
    }
    _sprites.clear();
    super.dispose();
  }

  void _onSceneStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed || _paused || !mounted) return;
    if (_index + 1 < widget.cutscene.frames.length) {
      _advanceScene();
    } else {
      setState(() => _captionFull = true);
    }
  }

  void _advanceScene() {
    if (_index + 1 < widget.cutscene.frames.length) {
      setState(() {
        _index++;
        _captionFull = false;
      });
      if (!_paused) {
        _sceneCtrl.forward(from: 0.0);
      } else {
        _sceneCtrl.value = 0.0;
      }
    } else {
      Navigator.of(context).pop();
    }
  }

  void _togglePause() {
    setState(() => _paused = !_paused);
    if (_paused) {
      _sceneCtrl.stop();
      _fxCtrl.stop();
    } else {
      if (_sceneCtrl.value < 1.0) {
        _sceneCtrl.forward();
      }
      _fxCtrl.repeat();
    }
  }

  void _revealCaption() {
    if (!_captionFull && _sceneCtrl.value < 0.55) {
      setState(() => _captionFull = true);
    }
  }

  String _visibleCaption(String fullCaption, double sceneT) {
    if (_captionFull || sceneT >= 0.55) return fullCaption;
    final ratio = (sceneT / 0.55).clamp(0.0, 1.0);
    final chars = (fullCaption.length * ratio).round().clamp(
      1,
      fullCaption.length,
    );
    return fullCaption.substring(0, chars);
  }

  static double _sceneAlignY(String sceneKey) {
    switch (sceneKey) {
      case 'morning_shuttle':
        return 0.45;
      case 'dark_racks':
      case 'gate_crowd':
      case 'campus_online':
        return 0.35;
      case 'bfpt_alarm':
        return 0.25;
      default:
        return 0.0;
    }
  }

  (double scale, Offset translate) _cameraTransform(String sceneKey, double t) {
    final ease = Curves.easeInOutSine.transform(t.clamp(0.0, 1.0));
    switch (sceneKey) {
      case 'storm_bay':
        final double scale = 1.04 + 0.06 * ease;
        final double jolt = (t > 0.24 && t < 0.29) || (t > 0.72 && t < 0.77)
            ? math.sin(t * 140) * 3.0
            : 0.0;
        return (scale, Offset(-10.0 * (ease - 0.5) + jolt, -4.0 * ease));
      case 'dark_racks':
        return (1.05 + 0.06 * ease, Offset(0.0, 10.0 * (0.5 - ease)));
      case 'morning_shuttle':
        return (
          1.05 + 0.05 * ease,
          Offset(12.0 * (0.5 - ease), 3.0 * (ease - 0.5)),
        );
      case 'white_room_boot':
        return (1.03 + 0.06 * ease, Offset(0.0, -5.0 * ease));
      case 'bfpt_alarm':
        return (
          1.05 + 0.05 * ease,
          Offset(-12.0 * ease + 6.0, 4.0 * (0.5 - ease)),
        );
      case 'gate_crowd':
        return (1.04 + 0.06 * ease, Offset(10.0 * (ease - 0.5), -4.0 * ease));
      case 'corkboard_threads':
        return (
          1.04 + 0.05 * ease,
          Offset(-10.0 * ease + 5.0, 3.0 * (0.5 - ease)),
        );
      case 'campus_online':
        return (1.03 + 0.06 * ease, Offset(8.0 * (0.5 - ease), -6.0 * ease));
      default:
        return (1.03 + 0.04 * ease, Offset.zero);
    }
  }

  @override
  Widget build(BuildContext context) {
    final frame = widget.cutscene.frames[_index];
    final isLast = _index == widget.cutscene.frames.length - 1;
    final alignY = _sceneAlignY(frame.sceneKey);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    return SizedBox.expand(
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Layer 1 & 2: Full-bleed stage with camera pan, live moving objects & grounded cast
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _revealCaption,
              child: ClipRect(
                child: AnimatedBuilder(
                  animation: Listenable.merge([_sceneCtrl, _fxCtrl]),
                  builder: (context, _) {
                    final sceneT = reduceMotion ? 0.0 : _sceneCtrl.value;
                    final fxT = reduceMotion ? 0.0 : _fxCtrl.value;
                    final (camScale, camOffset) = reduceMotion
                        ? (1.0, Offset.zero)
                        : _cameraTransform(frame.sceneKey, sceneT);

                    return Stack(
                      fit: StackFit.expand,
                      children: [
                        AnimatedSwitcher(
                          duration: gameMotionDuration(
                            context,
                            const Duration(milliseconds: 450),
                          ),
                          switchInCurve: Curves.easeInOutCubic,
                          switchOutCurve: Curves.easeInOutCubic,
                          child: SizedBox.expand(
                            key: ValueKey<String>(
                              '${widget.cutscene.id}:$_index:${frame.sceneKey}',
                            ),
                            child: Transform(
                              alignment: Alignment.center,
                              transform: Matrix4.identity()
                                ..translateByDouble(
                                  camOffset.dx,
                                  camOffset.dy,
                                  0.0,
                                  1.0,
                                )
                                ..scaleByDouble(camScale, camScale, 1.0, 1.0),
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  Image.asset(
                                    'assets/images/cutscenes/${frame.sceneKey}.png',
                                    fit: BoxFit.cover,
                                    alignment: Alignment(0.0, alignY),
                                    filterQuality: FilterQuality.none,
                                    errorBuilder: (_, _, _) => CustomPaint(
                                      painter: _CutsceneArtPainter(
                                        sceneKey: frame.sceneKey,
                                      ),
                                      child: const SizedBox.expand(),
                                    ),
                                  ),
                                  CustomPaint(
                                    painter: _CutsceneStagePainter(
                                      sceneKey: frame.sceneKey,
                                      alignY: alignY,
                                      fxT: fxT,
                                      sceneT: sceneT,
                                      sprites: _sprites,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),

                        // Subtle cinema scanline pass
                        Positioned.fill(
                          child: IgnorePointer(
                            child: CustomPaint(
                              painter: _ScanlineOverlayPainter(),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),

          // Layer 3: Cinema top/bottom gradient scrims & letterbox framing
          Positioned.fill(
            child: IgnorePointer(
              child: Column(
                children: [
                  Container(
                    height: 6,
                    color: Colors.black.withValues(alpha: 0.78),
                  ),
                  Container(
                    height: 82,
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0xCC040812), Color(0x00040812)],
                      ),
                    ),
                  ),
                  const Spacer(),
                  Container(
                    height: 136,
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Color(0x00040812),
                          Color(0xD9040812),
                          Color(0xF5040812),
                        ],
                      ),
                    ),
                  ),
                  Container(
                    height: 4,
                    color: Colors.black.withValues(alpha: 0.85),
                  ),
                ],
              ),
            ),
          ),

          // Layer 4: Top HUD bar (chapter/scene title, pips, pause, skip)
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              bottom: false,
              child: GameEntrance(
                from: const Offset(0, -12),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(18, 10, 18, 0),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            GameContentTransition(
                              selection: _index,
                              child: Text(
                                '${widget.cutscene.header} · ${frame.title}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontFamily: 'Silkscreen',
                                  color: HudPalette.amber,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  shadows: [
                                    Shadow(
                                      color: Colors.black,
                                      blurRadius: 6,
                                      offset: Offset(0, 1),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 5),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                ...List.generate(
                                  widget.cutscene.frames.length,
                                  (i) {
                                    final active = i == _index;
                                    return AnimatedContainer(
                                      duration: gameMotionDuration(
                                        context,
                                        const Duration(milliseconds: 180),
                                      ),
                                      curve: Curves.easeOutCubic,
                                      width: active ? 18 : 8,
                                      height: 5,
                                      margin: const EdgeInsets.only(right: 4),
                                      color: active
                                          ? HudPalette.cyan
                                          : (i < _index
                                                ? const Color(0xFF22C55E)
                                                : const Color(0xAA283548)),
                                    );
                                  },
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  'SCENE ${_index + 1} / ${widget.cutscene.frames.length}',
                                  style: const TextStyle(
                                    fontFamily: 'Silkscreen',
                                    color: HudPalette.textPrimary,
                                    fontSize: 8.5,
                                    shadows: [
                                      Shadow(
                                        color: Colors.black,
                                        blurRadius: 4,
                                        offset: Offset(0, 1),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _OverlayPillButton(
                            key: const Key('cutscene_pause_btn'),
                            label: _paused ? 'PLAY' : 'PAUSE',
                            borderColor: _paused
                                ? HudPalette.amber
                                : HudPalette.cyan,
                            textColor: _paused
                                ? HudPalette.amber
                                : HudPalette.cyan,
                            onTap: _togglePause,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // Layer 5: Borderless bottom subtitle strip + NEXT/CONTINUE
          Positioned(
            left: 0,
            right: 0,
            bottom: 10,
            child: SafeArea(
              top: false,
              child: GameEntrance(
                from: const Offset(0, 15),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.all(Radius.circular(9)),
                          color: HudPalette.bgSlot,
                          border: Border.all(
                            color: HudPalette.cyan,
                            width: 1.5,
                          ),
                          boxShadow: const [
                            BoxShadow(color: Color(0x99000000), blurRadius: 8),
                          ],
                        ),
                        child: Image.asset(
                          frame.portraitAsset,
                          fit: BoxFit.cover,
                          filterQuality: FilterQuality.none,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: _revealCaption,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                frame.speakerName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontFamily: 'Silkscreen',
                                  color: HudPalette.cyan,
                                  fontSize: 9,
                                  fontWeight: FontWeight.w700,
                                  shadows: [
                                    Shadow(
                                      color: Colors.black,
                                      blurRadius: 5,
                                      offset: Offset(0, 1),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 3),
                              AnimatedBuilder(
                                animation: _sceneCtrl,
                                builder: (context, _) => Text(
                                  _visibleCaption(
                                    frame.caption,
                                    _sceneCtrl.value,
                                  ),
                                  maxLines: 3,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 13,
                                    height: 1.3,
                                    shadows: [
                                      Shadow(
                                        color: Colors.black,
                                        blurRadius: 6,
                                        offset: Offset(0, 1),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      CyberButton(
                        label: isLast ? 'CONTINUE' : 'NEXT',
                        width: 132,
                        height: 34,
                        variant: PixelButtonVariant.primary,
                        onTap: _advanceScene,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // Layer 6: Edge-to-edge beat progress bar
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: AnimatedBuilder(
              animation: _sceneCtrl,
              builder: (context, _) => Container(
                height: 3,
                color: const Color(0xFF0A1222),
                alignment: Alignment.centerLeft,
                child: FractionallySizedBox(
                  widthFactor: _sceneCtrl.value.clamp(0.0, 1.0),
                  child: Container(
                    height: 3,
                    color: _paused ? HudPalette.amber : HudPalette.cyan,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _OverlayPillButton extends StatelessWidget {
  const _OverlayPillButton({
    super.key,
    required this.label,
    required this.borderColor,
    required this.textColor,
    required this.onTap,
  });

  final String label;
  final Color borderColor;
  final Color textColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GamePressable(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.all(Radius.circular(9)),
          color: const Color(0xBB09111E),
          border: Border.all(color: borderColor, width: 1.4),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: 'Silkscreen',
            color: textColor,
            fontSize: 8.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

/// Sprite sheet direction row index (`0=SE, 1=SW, 2=NE, 3=NW, 4=S, 5=N, 6=E, 7=W`).
/// Coordinates (`startPos`, `endPos`) live in normalized `960x540` image space.
class _CutsceneActor {
  const _CutsceneActor({
    required this.spriteId,
    required this.startPos,
    required this.endPos,
    required this.moveStart,
    required this.moveEnd,
    required this.walkRow,
    required this.idleRow,
    this.startScale = 1.15,
    this.endScale = 1.15,
    this.walkSpeed = 1.0,
    this.hopAmp = 0.0,
    this.emote,
    this.emoteColor = const Color(0xFFF3A833),
    this.hasFlashlight = false,
  });

  final String spriteId;
  final Offset startPos;
  final Offset endPos;
  final double moveStart;
  final double moveEnd;
  final int walkRow;
  final int idleRow;
  final double startScale;
  final double endScale;
  final double walkSpeed;
  final double hopAmp;
  final String? emote;
  final Color emoteColor;
  final bool hasFlashlight;

  static List<_CutsceneActor> actorsForScene(String sceneKey) {
    switch (sceneKey) {
      case 'dark_racks':
        return const [
          _CutsceneActor(
            spriteId: 'marco',
            startPos: Offset(0.55, 0.79),
            endPos: Offset(0.60, 0.68),
            moveStart: 0.06,
            moveEnd: 0.65,
            walkRow: 5, // N
            idleRow: 3, // NW
            startScale: 1.15,
            endScale: 0.88,
            hasFlashlight: true,
            emote: '!',
            emoteColor: Color(0xFFF87171),
          ),
          _CutsceneActor(
            spriteId: 'ping',
            startPos: Offset(0.49, 0.81),
            endPos: Offset(0.54, 0.72),
            moveStart: 0.14,
            moveEnd: 0.72,
            walkRow: 2, // NE
            idleRow: 0, // SE
            startScale: 0.92,
            endScale: 0.74,
            hopAmp: 3.0,
          ),
        ];

      case 'morning_shuttle':
        return const [
          _CutsceneActor(
            spriteId: 'player',
            startPos: Offset(0.54, 0.79),
            endPos: Offset(0.41, 0.78),
            moveStart: 0.14,
            moveEnd: 0.74,
            walkRow: 7, // W
            idleRow: 7, // W
            startScale: 1.02,
            endScale: 1.02,
            emote: 'HI',
            emoteColor: Color(0xFF38BDF8),
          ),
          _CutsceneActor(
            spriteId: 'ping',
            startPos: Offset(0.57, 0.81),
            endPos: Offset(0.47, 0.80),
            moveStart: 0.20,
            moveEnd: 0.78,
            walkRow: 7, // W
            idleRow: 1, // SW
            startScale: 0.80,
            endScale: 0.80,
            hopAmp: 3.5,
          ),
        ];

      case 'white_room_boot':
        return const [
          _CutsceneActor(
            spriteId: 'player',
            startPos: Offset(0.34, 0.74),
            endPos: Offset(0.487, 0.675),
            moveStart: 0.08,
            moveEnd: 0.62,
            walkRow: 2, // NE
            idleRow: 0, // SE
            startScale: 1.20,
            endScale: 1.15,
          ),
          _CutsceneActor(
            spriteId: 'ping',
            startPos: Offset(0.26, 0.62),
            endPos: Offset(0.41, 0.67),
            moveStart: 0.12,
            moveEnd: 0.68,
            walkRow: 6, // E
            idleRow: 0, // SE
            startScale: 0.98,
            endScale: 0.95,
            hopAmp: 4.0,
            emote: 'OK',
            emoteColor: Color(0xFF22C55E),
          ),
        ];

      case 'bfpt_alarm':
        return const [
          _CutsceneActor(
            spriteId: 'liza',
            startPos: Offset(0.28, 0.57),
            endPos: Offset(0.45, 0.67),
            moveStart: 0.08,
            moveEnd: 0.68,
            walkRow: 0, // SE
            idleRow: 0, // SE
            startScale: 1.10,
            endScale: 1.18,
            walkSpeed: 1.15,
            emote: '!',
            emoteColor: Color(0xFFF87171),
          ),
          _CutsceneActor(
            spriteId: 'tonyo',
            startPos: Offset(0.46, 0.68),
            endPos: Offset(0.70, 0.76),
            moveStart: 0.05,
            moveEnd: 0.64,
            walkRow: 0, // SE
            idleRow: 2, // NE
            startScale: 1.16,
            endScale: 1.22,
            walkSpeed: 1.25,
          ),
        ];

      case 'gate_crowd':
        return const [
          _CutsceneActor(
            spriteId: 'cora',
            startPos: Offset(0.64, 0.75),
            endPos: Offset(0.64, 0.75),
            moveStart: 0.0,
            moveEnd: 0.25,
            walkRow: 0, // SE
            idleRow: 0, // SE
            startScale: 0.98,
            endScale: 0.98,
            emote: 'UP',
            emoteColor: Color(0xFF22C55E),
          ),
          _CutsceneActor(
            spriteId: 'jay',
            startPos: Offset(0.18, 0.80),
            endPos: Offset(0.55, 0.76),
            moveStart: 0.02,
            moveEnd: 0.88,
            walkRow: 2, // NE
            idleRow: 2, // NE
            startScale: 1.00,
            endScale: 0.94,
          ),
          _CutsceneActor(
            spriteId: 'lito',
            startPos: Offset(0.32, 0.82),
            endPos: Offset(0.59, 0.78),
            moveStart: 0.08,
            moveEnd: 0.92,
            walkRow: 2, // NE
            idleRow: 2, // NE
            startScale: 1.02,
            endScale: 0.95,
          ),
          _CutsceneActor(
            spriteId: 'jessa',
            startPos: Offset(0.84, 0.80),
            endPos: Offset(0.69, 0.76),
            moveStart: 0.06,
            moveEnd: 0.85,
            walkRow: 3, // NW
            idleRow: 3, // NW
            startScale: 1.00,
            endScale: 0.94,
          ),
          _CutsceneActor(
            spriteId: 'bea',
            startPos: Offset(0.10, 0.78),
            endPos: Offset(0.36, 0.79),
            moveStart: 0.06,
            moveEnd: 0.80,
            walkRow: 6, // E
            idleRow: 0, // SE
            startScale: 0.96,
            endScale: 0.96,
          ),
          _CutsceneActor(
            spriteId: 'aileen',
            startPos: Offset(0.88, 0.79),
            endPos: Offset(0.75, 0.78),
            moveStart: 0.12,
            moveEnd: 0.90,
            walkRow: 7, // W
            idleRow: 3, // NW
            startScale: 0.98,
            endScale: 0.94,
          ),
        ];

      case 'campus_online':
        return const [
          _CutsceneActor(
            spriteId: 'marco',
            startPos: Offset(0.20, 0.81),
            endPos: Offset(0.35, 0.79),
            moveStart: 0.04,
            moveEnd: 0.50,
            walkRow: 6, // E
            idleRow: 0, // SE
            startScale: 0.90,
            endScale: 0.88,
          ),
          _CutsceneActor(
            spriteId: 'gil',
            startPos: Offset(0.80, 0.79),
            endPos: Offset(0.65, 0.78),
            moveStart: 0.04,
            moveEnd: 0.50,
            walkRow: 7, // W
            idleRow: 1, // SW
            startScale: 0.90,
            endScale: 0.88,
          ),
          _CutsceneActor(
            spriteId: 'player',
            startPos: Offset(0.38, 0.81),
            endPos: Offset(0.47, 0.79),
            moveStart: 0.10,
            moveEnd: 0.62,
            walkRow: 2, // NE
            idleRow: 4, // S
            startScale: 0.94,
            endScale: 0.90,
            emote: 'OK',
            emoteColor: Color(0xFF4ADE80),
          ),
          _CutsceneActor(
            spriteId: 'ping',
            startPos: Offset(0.62, 0.81),
            endPos: Offset(0.54, 0.80),
            moveStart: 0.14,
            moveEnd: 0.66,
            walkRow: 3, // NW
            idleRow: 4, // S
            startScale: 0.82,
            endScale: 0.80,
            hopAmp: 4.0,
          ),
        ];

      default:
        return const [];
    }
  }
}

class _CutsceneStagePainter extends CustomPainter {
  const _CutsceneStagePainter({
    required this.sceneKey,
    required this.alignY,
    required this.fxT,
    required this.sceneT,
    required this.sprites,
  });

  final String sceneKey;
  final double alignY;
  final double fxT;
  final double sceneT;
  final Map<String, ui.Image> sprites;

  static Rect _imageRectForCover(Size canvasSize, double alignY) {
    const double imgW = 960.0;
    const double imgH = 540.0;
    final double scale = math.max(
      canvasSize.width / imgW,
      canvasSize.height / imgH,
    );
    final double drawW = imgW * scale;
    final double drawH = imgH * scale;
    final double left = (canvasSize.width - drawW) * 0.5;
    final double top = (canvasSize.height - drawH) * (0.5 + alignY * 0.5);
    return Rect.fromLTWH(left, top, drawW, drawH);
  }

  static Offset _pt(Rect imgRect, double ix, double iy) => Offset(
    imgRect.left + ix * imgRect.width,
    imgRect.top + iy * imgRect.height,
  );

  @override
  void paint(Canvas canvas, Size size) {
    final Rect imgRect = _imageRectForCover(size, alignY);
    _paintMovingEnvironment(canvas, size, imgRect);
    _paintActors(canvas, imgRect);
  }

  void _paintMovingEnvironment(Canvas canvas, Size size, Rect imgRect) {
    final w = size.width;
    final h = size.height;

    switch (sceneKey) {
      case 'storm_bay':
        // Rolling storm cloud bands, bay wave glints, heavy rain & lightning pole sparks
        final cloudPaint = Paint()..color = const Color(0x33071022);
        for (int i = 0; i < 4; i++) {
          final cx = ((i * w * 0.28 + fxT * w * 0.6) % (w + 140)) - 70;
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromLTWH(cx, h * (0.08 + (i % 2) * 0.08), 110, 22),
              const Radius.circular(8),
            ),
            cloudPaint,
          );
        }
        final wavePaint = Paint()..color = const Color(0x6638E8FF);
        for (int i = 0; i < 8; i++) {
          final wx = ((i * 110 - fxT * 140) % (w + 80)) - 20;
          final p = _pt(imgRect, 0.0, 0.56 + (i % 3) * 0.03);
          canvas.drawRect(Rect.fromLTWH(wx, p.dy, 24, 2.5), wavePaint);
        }
        final rainPaint = Paint()
          ..color = const Color(0x7793C5FD)
          ..strokeWidth = 1.5;
        for (int i = 0; i < 48; i++) {
          final sx = ((i * 53 + fxT * w * 1.45) % (w + 60)) - 30;
          final sy = ((i * 37 + fxT * h * 2.5) % (h + 40)) - 20;
          canvas.drawLine(Offset(sx, sy), Offset(sx - 11, sy + 22), rainPaint);
        }
        final bool flashA = sceneT > 0.23 && sceneT < 0.29;
        final bool flashB = sceneT > 0.71 && sceneT < 0.77;
        final bool blackedOut = sceneT > 0.29;
        if (blackedOut) {
          // Dim warm campus windows after the power surge strikes
          final darkWin = Paint()..color = const Color(0xCC0A1222);
          final winCenters = [
            _pt(imgRect, 0.575, 0.77),
            _pt(imgRect, 0.625, 0.755),
            _pt(imgRect, 0.822, 0.785),
          ];
          for (final wc in winCenters) {
            canvas.drawRect(
              Rect.fromCenter(center: wc, width: 22, height: 14),
              darkWin,
            );
          }
        }
        if (flashA || flashB) {
          canvas.drawRect(
            Rect.fromLTWH(0, 0, w, h),
            Paint()..color = const Color(0x55E0F2FE),
          );
          final sparkPaint = Paint()..color = const Color(0xFFFDE047);
          final strikeTargets = [
            _pt(imgRect, 0.615, 0.45),
            _pt(imgRect, 0.418, 0.39),
          ];
          for (final st in strikeTargets) {
            for (int k = 0; k < 6; k++) {
              final ang = k * math.pi / 3 + fxT * 12;
              final dist = 8 + (fxT * 42) % 24;
              canvas.drawRect(
                Rect.fromCenter(
                  center: Offset(
                    st.dx + math.cos(ang) * dist,
                    st.dy + math.sin(ang) * dist,
                  ),
                  width: 4,
                  height: 4,
                ),
                sparkPaint,
              );
            }
          }
        }
        break;

      case 'dark_racks':
        final double sweepX = ((fxT * 1.3) % 1.0) * w;
        canvas.drawRect(
          Rect.fromLTWH(sweepX - 20, 0, 40, h),
          Paint()..color = const Color(0x1838E8FF),
        );
        // Cascading green -> red rack LEDs anchored onto left & right rack faces
        for (int row = 0; row < 6; row++) {
          final pL = _pt(imgRect, 0.16, 0.24 + row * 0.085);
          final pR = _pt(imgRect, 0.84, 0.25 + row * 0.085);
          final tripped = sceneT > (0.14 + row * 0.11);
          final blink = ((fxT * 8 + row) % 2) < 1;
          final Color ledCol = tripped
              ? (blink ? const Color(0xEEEF4444) : const Color(0x44EF4444))
              : const Color(0xCC22C55E);
          final p = Paint()..color = ledCol;
          canvas.drawCircle(pL, 3.0, p);
          canvas.drawCircle(pR, 3.0, p);
        }
        break;

      case 'morning_shuttle':
        final beamAlpha = 0.08 + 0.06 * math.sin(fxT * math.pi * 2);
        final beam = Path()
          ..moveTo(w * 0.78, 0)
          ..lineTo(w, 0)
          ..lineTo(w * 0.56, h)
          ..lineTo(w * 0.34, h)
          ..close();
        canvas.drawPath(
          beam,
          Paint()..color = Color.fromRGBO(253, 224, 71, beamAlpha),
        );
        // Shuttle roof hazard lights, headlights & exhaust tied to image coordinates
        final hazardOn = (fxT * 6).floor().isEven;
        if (hazardOn) {
          canvas.drawCircle(
            _pt(imgRect, 0.625, 0.575),
            6.5,
            Paint()..color = const Color(0x99F59E0B),
          );
          canvas.drawCircle(
            _pt(imgRect, 0.588, 0.725),
            8.5,
            Paint()..color = const Color(0x55FEF08A),
          );
        }
        final exhaustOrigin = _pt(imgRect, 0.818, 0.755);
        for (int i = 0; i < 4; i++) {
          final age = (fxT * 1.6 + i * 0.25) % 1.0;
          canvas.drawCircle(
            Offset(exhaustOrigin.dx + age * 26, exhaustOrigin.dy - age * 20),
            3.5 + age * 6,
            Paint()..color = Color.fromRGBO(226, 232, 240, (1.0 - age) * 0.35),
          );
        }
        break;

      case 'white_room_boot':
        final pulse = (fxT * 2) % 1.0;
        final ringCenter = _pt(imgRect, 0.487, 0.675);
        canvas.drawCircle(
          ringCenter,
          16 + pulse * 34,
          Paint()
            ..color = Color.fromRGBO(56, 232, 255, (1.0 - pulse) * 0.55)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.2,
        );
        final pA = _pt(imgRect, 0.365, 0.43);
        final pB = _pt(imgRect, 0.695, 0.66);
        canvas.drawLine(
          pA,
          pB,
          Paint()
            ..color = const Color(0x8822C55E)
            ..strokeWidth = 2.5,
        );
        for (int i = 0; i < 4; i++) {
          final frac = (fxT * 1.8 + i * 0.25) % 1.0;
          final pos = Offset.lerp(pA, pB, frac)!;
          canvas.drawRect(
            Rect.fromCenter(center: pos, width: 7, height: 7),
            Paint()
              ..color = i.isEven
                  ? const Color(0xEE22C55E)
                  : const Color(0xEE38E8FF),
          );
        }
        break;

      case 'bfpt_alarm':
        final alarmPulse = 0.5 + 0.5 * math.sin(fxT * math.pi * 6);
        canvas.drawRect(
          Rect.fromLTWH(0, 0, w, h),
          Paint()
            ..color = Color.fromRGBO(239, 68, 68, 0.14 * alarmPulse)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 14,
        );
        final ripple = (fxT * 2) % 1.0;
        canvas.drawOval(
          Rect.fromCenter(
            center: _pt(imgRect, 0.84, 0.82),
            width: 24 + ripple * 48,
            height: 8 + ripple * 16,
          ),
          Paint()
            ..color = Color.fromRGBO(56, 232, 255, (1.0 - ripple) * 0.65)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.8,
        );
        if ((fxT * 10).floor() % 3 == 0) {
          final sp = Paint()
            ..color = const Color(0xFFFDE047)
            ..strokeWidth = 2;
          final rk = _pt(imgRect, 0.90, 0.73);
          canvas.drawLine(rk, rk + const Offset(-14, 14), sp);
          canvas.drawLine(rk, rk + const Offset(12, 16), sp);
        }
        final mistPaint = Paint()..color = const Color(0x30E0F2FE);
        for (int i = 0; i < 6; i++) {
          final mx = ((i * 95 + fxT * 110) % (w + 100)) - 60;
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromLTWH(mx, h * (0.72 + (i % 2) * 0.08), 88, 14),
              const Radius.circular(6),
            ),
            mistPaint,
          );
        }
        break;

      case 'gate_crowd':
        final cloudPaint = Paint()..color = const Color(0x44FFFFFF);
        for (int i = 0; i < 3; i++) {
          final cx = ((i * w * 0.34 + fxT * 90) % (w + 120)) - 60;
          canvas.drawRect(
            Rect.fromLTWH(cx, h * (0.10 + i * 0.05), 76, 12),
            cloudPaint,
          );
        }
        if ((fxT * 4).floor().isEven) {
          canvas.drawCircle(
            _pt(imgRect, 0.545, 0.61),
            5,
            Paint()..color = const Color(0xAA4ADE80),
          );
        }
        final motePaint = Paint()..color = const Color(0x88FEF08A);
        for (int i = 0; i < 12; i++) {
          final mx = ((i * 61 + fxT * 45) % w);
          final my = (h * 0.22) + ((i * 29 + fxT * 24) % (h * 0.58));
          canvas.drawRect(Rect.fromLTWH(mx, my, 3, 3), motePaint);
        }
        break;

      case 'corkboard_threads':
        final tracer = fxT % 1.0;
        final pts = [
          _pt(imgRect, 0.168, 0.175),
          _pt(imgRect, 0.394, 0.152),
          _pt(imgRect, 0.590, 0.182),
          _pt(imgRect, 0.226, 0.552),
          _pt(imgRect, 0.494, 0.568),
        ];
        final target = _pt(imgRect, 0.766, 0.40);
        final dotPaint = Paint()..color = const Color(0xEE38E8FF);
        for (final p in pts) {
          final pos = Offset.lerp(p, target, tracer)!;
          canvas.drawCircle(pos, 3.8, dotPaint);
        }
        // Moving forensic target reticle stepping across clues onto Rogue Rig
        final stopList = [...pts, target];
        final double stepPos = (sceneT * (stopList.length - 1)).clamp(
          0.0,
          stopList.length - 1.0,
        );
        final int idxA = stepPos.floor().clamp(0, stopList.length - 2);
        final Offset scanCenter = Offset.lerp(
          stopList[idxA],
          stopList[idxA + 1],
          stepPos - idxA,
        )!;
        canvas.drawRect(
          Rect.fromCenter(center: scanCenter, width: 22, height: 22),
          Paint()
            ..color = const Color(0xCC38E8FF)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.0,
        );
        final wave = (fxT * 2.2) % 1.0;
        canvas.drawCircle(
          _pt(imgRect, 0.85, 0.34),
          14 + wave * 36,
          Paint()
            ..color = Color.fromRGBO(239, 68, 68, (1.0 - wave) * 0.55)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.0,
        );
        break;

      case 'campus_online':
        final glintPaint = Paint()..color = const Color(0x99E0F2FE);
        for (int i = 0; i < 8; i++) {
          final gx = ((i * 70 + fxT * 50) % w);
          final gy = _pt(imgRect, 0.0, 0.39 + (i % 3) * 0.025).dy;
          canvas.drawRect(Rect.fromLTWH(gx, gy, 16, 2), glintPaint);
        }
        final anchors = [
          _pt(imgRect, 0.156, 0.51),
          _pt(imgRect, 0.324, 0.58),
          _pt(imgRect, 0.512, 0.50),
          _pt(imgRect, 0.712, 0.58),
          _pt(imgRect, 0.875, 0.475),
        ];
        for (int i = 0; i < anchors.length - 1; i++) {
          final t = (fxT * 1.6 + i * 0.22) % 1.0;
          final a = anchors[i];
          final b = anchors[i + 1];
          final px = a.dx + (b.dx - a.dx) * t;
          final py = a.dy + (b.dy - a.dy) * t - math.sin(math.pi * t) * 28;
          canvas.drawCircle(
            Offset(px, py),
            4.2,
            Paint()
              ..color = i.isEven
                  ? const Color(0xEE4ADE80)
                  : const Color(0xEE38E8FF),
          );
        }
        final sparkPaint = Paint()..color = const Color(0xAA4ADE80);
        for (int i = 0; i < 14; i++) {
          final sx = w * 0.2 + ((i * 57 + fxT * 30) % (w * 0.6));
          final sy = h * 0.86 - ((i * 31 + fxT * 85) % (h * 0.45));
          canvas.drawRect(Rect.fromLTWH(sx, sy, 3.5, 3.5), sparkPaint);
        }
        break;
    }
  }

  void _paintActors(Canvas canvas, Rect imgRect) {
    final actors = _CutsceneActor.actorsForScene(sceneKey);
    if (actors.isEmpty) return;

    final double baseUnit = imgRect.height / 420.0;

    final resolved =
        <(_CutsceneActor actor, Offset normPos, double scale, bool moving)>[];
    for (final actor in actors) {
      final bool moving;
      final Offset pos;
      final double charScale;
      if (sceneT < actor.moveStart) {
        moving = false;
        pos = actor.startPos;
        charScale = actor.startScale;
      } else if (sceneT <= actor.moveEnd) {
        final localT =
            ((sceneT - actor.moveStart) /
                    math.max(0.01, actor.moveEnd - actor.moveStart))
                .clamp(0.0, 1.0);
        final eased = Curves.easeInOutSine.transform(localT);
        pos = Offset.lerp(actor.startPos, actor.endPos, eased)!;
        charScale =
            actor.startScale + (actor.endScale - actor.startScale) * eased;
        moving = (actor.endPos - actor.startPos).distance > 0.005;
      } else {
        moving = false;
        pos = actor.endPos;
        charScale = actor.endScale;
      }
      resolved.add((actor, pos, charScale * baseUnit, moving));
    }

    // Y-sort so foreground sprites overlap background sprites cleanly.
    resolved.sort((a, b) => a.$2.dy.compareTo(b.$2.dy));

    for (final (actor, normPos, pxScale, moving) in resolved) {
      final foot = _pt(imgRect, normPos.dx, normPos.dy);
      final double bounce = moving && actor.hopAmp > 0
          ? -actor.hopAmp * math.sin(fxT * math.pi * 10).abs()
          : 0.0;

      // Flashlight cone behind Marco inside dark server aisle
      if (actor.hasFlashlight) {
        final sweep = math.sin(fxT * math.pi * 2) * 16 * baseUnit;
        final beam = Path()
          ..moveTo(foot.dx - 4 * pxScale, foot.dy - 36 * pxScale)
          ..lineTo(foot.dx - 78 * pxScale + sweep, foot.dy - 68 * pxScale)
          ..lineTo(foot.dx - 24 * pxScale + sweep, foot.dy - 92 * pxScale)
          ..close();
        canvas.drawPath(beam, Paint()..color = const Color(0x337DD3FC));
      }

      // Ground contact shadow right beneath feet
      canvas.drawOval(
        Rect.fromCenter(center: foot, width: 24 * pxScale, height: 8 * pxScale),
        Paint()..color = const Color(0x77000000),
      );

      final img = sprites[actor.spriteId];
      final double spriteW = 48.0 * pxScale;
      final double spriteH = 72.0 * pxScale;
      // Anchor matches FlameSpriteRegistry.characterFeetAnchor `(24, 66) / (48, 72)`.
      final dst = Rect.fromLTWH(
        foot.dx - spriteW * 0.5,
        foot.dy - spriteH * (66.0 / 72.0) + bounce,
        spriteW,
        spriteH,
      );

      if (img != null) {
        final int row = moving ? actor.walkRow : actor.idleRow;
        final int col = moving
            ? 2 + ((fxT * 10 * actor.walkSpeed).floor() % 6)
            : ((fxT * 2.4).floor() % 2);
        final src = Rect.fromLTWH(col * 48.0, row * 72.0, 48.0, 72.0);
        canvas.drawImageRect(
          img,
          src,
          dst,
          Paint()..filterQuality = FilterQuality.none,
        );
      } else {
        canvas.drawRect(
          Rect.fromCenter(
            center: Offset(foot.dx, foot.dy - 18 * pxScale + bounce),
            width: 14 * pxScale,
            height: 28 * pxScale,
          ),
          Paint()..color = actor.emoteColor,
        );
      }

      // Emote callout bubble above arrived character
      if (actor.emote != null && sceneT >= actor.moveEnd) {
        final bob = math.sin(fxT * math.pi * 4) * 2.0;
        final bubbleCenter = Offset(foot.dx, dst.top - 10 + bob);
        final bubbleRect = RRect.fromRectAndRadius(
          Rect.fromCenter(center: bubbleCenter, width: 22, height: 14),
          const Radius.circular(3),
        );
        canvas.drawRRect(bubbleRect, Paint()..color = const Color(0xEE0B1220));
        canvas.drawRRect(
          bubbleRect,
          Paint()
            ..color = actor.emoteColor
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.4,
        );
        final tp = TextPainter(
          text: TextSpan(
            text: actor.emote,
            style: TextStyle(
              fontFamily: 'Silkscreen',
              color: actor.emoteColor,
              fontSize: 8,
              fontWeight: FontWeight.w700,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(
          canvas,
          Offset(
            bubbleCenter.dx - tp.width / 2,
            bubbleCenter.dy - tp.height / 2,
          ),
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _CutsceneStagePainter oldDelegate) =>
      oldDelegate.fxT != fxT ||
      oldDelegate.sceneT != sceneT ||
      oldDelegate.sceneKey != sceneKey ||
      oldDelegate.alignY != alignY ||
      oldDelegate.sprites.length != sprites.length;
}

class _ScanlineOverlayPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final scanPaint = Paint()..color = const Color(0x0D000000);
    for (double y = 0; y < size.height; y += 4) {
      canvas.drawRect(Rect.fromLTWH(0, y, size.width, 1), scanPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _ScanlineOverlayPainter oldDelegate) => false;
}

class _CutsceneArtPainter extends CustomPainter {
  const _CutsceneArtPainter({required this.sceneKey});

  final String sceneKey;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    if (sceneKey == 'white_room_boot') {
      canvas.drawRect(
        Rect.fromLTWH(0, 0, w, h),
        Paint()..color = const Color(0xFFF1F6FB),
      );
      final gridPaint = Paint()
        ..color = const Color(0xFFD0E7F7)
        ..strokeWidth = 1;
      for (double x = 0; x < w; x += 24) {
        canvas.drawLine(Offset(x, 0), Offset(x, h), gridPaint);
      }
      for (double y = 0; y < h; y += 24) {
        canvas.drawLine(Offset(0, y), Offset(w, y), gridPaint);
      }
      canvas.drawCircle(
        Offset(w * 0.5, h * 0.55),
        22,
        Paint()
          ..color = const Color(0xFF38BDF8)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3,
      );
      return;
    }

    canvas.drawRect(
      Rect.fromLTWH(0, 0, w, h),
      Paint()..color = const Color(0xFF0A1426),
    );
    canvas.drawRect(
      Rect.fromLTWH(0, h * 0.62, w, h * 0.38),
      Paint()..color = const Color(0xFF0E2340),
    );
  }

  @override
  bool shouldRepaint(covariant _CutsceneArtPainter oldDelegate) =>
      oldDelegate.sceneKey != sceneKey;
}
