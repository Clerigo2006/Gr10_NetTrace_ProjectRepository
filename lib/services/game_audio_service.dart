import 'dart:async';
import 'dart:math' as math;

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:nettrace_development/state/app_state.dart';

enum GameSfx {
  correct,
  retry,
  task,
  reward,
  door,
  locked,
  supply,
  cable,
  unplug,
  packet,
  clue,
  shuttle;

  static void playPacketResult(bool delivered) {
    (delivered ? packet : retry).play();
  }

  void play() => GameAudioService.instance.playEffect(this);
}

enum GameMusicScene {
  menu('audio/first_light_at_oroquieta.wav'),
  openingCutscene('audio/music/cutscene_opening.wav'),
  act1Cutscene('audio/music/cutscene_act1.wav'),
  act3Cutscene('audio/music/cutscene_act3.wav'),
  act5Cutscene('audio/music/cutscene_act5.wav'),
  endingCutscene('audio/music/cutscene_ending.wav'),
  campus('audio/music/campus.wav'),
  bsit('audio/music/bsit.wav'),
  bfpt('audio/music/bfpt.wav'),
  btled('audio/music/btled.wav'),
  registrar('audio/music/registrar.wav'),
  admin('audio/music/admin.wav'),
  instructor('audio/music/instructor.wav'),
  whiteRoom('audio/music/white_room.wav');

  const GameMusicScene(this.assetPath);

  final String assetPath;

  bool get isInGameScene => this != menu;

  static GameMusicScene forCutscene(String id) => switch (id) {
    'opening' => openingCutscene,
    'act1_clear' => act1Cutscene,
    'act3_clear' => act3Cutscene,
    'act5_clear' => act5Cutscene,
    'ending' => endingCutscene,
    _ => throw ArgumentError.value(
      id,
      'id',
      'No cutscene music is configured.',
    ),
  };

  static GameMusicScene forMapFolder(String folder) {
    if (folder == 'campus') return campus;
    if (folder == 'rooms/tutorial_white_room') return whiteRoom;
    if (!folder.startsWith('rooms/')) {
      throw ArgumentError.value(
        folder,
        'folder',
        'No music scene is configured for this map.',
      );
    }

    final room = folder.substring('rooms/'.length);
    if (room.startsWith('it_')) return bsit;
    if (room.startsWith('bfpt_')) return bfpt;
    if (room.startsWith('btled_')) return btled;
    if (room.startsWith('reg_')) return registrar;
    if (room.startsWith('admin_')) return admin;
    if (room.startsWith('instr_')) return instructor;
    throw ArgumentError.value(
      folder,
      'folder',
      'No music scene is configured for this map.',
    );
  }
}

class GameAudioService with WidgetsBindingObserver {
  GameAudioService._();

  static final GameAudioService instance = GameAudioService._();
  static final Uint8List _uiClickWave = _createUiClickWave();

  static final _effectContext = AudioContextConfig(
    focus: AudioContextConfigFocus.mixWithOthers,
  ).build();
  static final _musicContext = AudioContextConfig(
    focus: AudioContextConfigFocus.gain,
  ).build();
  static final _ambienceContext = AudioContextConfig(
    focus: AudioContextConfigFocus.mixWithOthers,
  ).build();

  Future<AudioPool>? _uiClickPool;
  final _effectPools = <GameSfx, Future<AudioPool>>{};

  Future<void> playEffect(GameSfx effect) async {
    if (!_initialized || !_foreground || effectiveUiVolume <= 0) return;
    final pending = _effectPools.putIfAbsent(
      effect,
      () => AudioPool.create(
        source: AssetSource('audio/sfx/${effect.name}.wav'),
        audioContext: _effectContext,
        minPlayers: 1,
        maxPlayers: 2,
      ),
    );
    try {
      final pool = await pending;
      if (_foreground && effectiveUiVolume > 0) {
        await pool.start(volume: effectiveUiVolume);
      }
    } catch (error) {
      if (_effectPools[effect] == pending) _effectPools.remove(effect);
      debugPrint('Sound effect playback failed: $error');
    }
  }

  bool _initialized = false;
  AudioPlayer? _music;
  AudioPlayer? _ambience;
  AudioPlayer? _busRideAmbience;
  bool _foreground = true;
  bool _trafficAmbienceLoaded = false;
  bool _busRideAmbienceLoaded = false;
  bool _busRideAmbienceActive = false;
  GameMusicScene _musicScene = GameMusicScene.menu;
  GameMusicScene? _activeMusicScene;
  (bool, double, double, GameMusicScene, bool, bool)? _musicRequest;
  Future<void> _musicUpdate = Future.value();

  GameMusicScene get musicScene => _musicScene;

  void setMusicScene(GameMusicScene scene) {
    if (_musicScene == scene) return;
    _musicScene = scene;
    _syncMusic();
  }

  void setBusRideAmbienceActive(bool active) {
    if (_busRideAmbienceActive == active) return;
    _busRideAmbienceActive = active;
    _syncMusic();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    _syncMusic();
  }

  void _syncMusic() {
    if (!_initialized) return;
    final settings = NetTraceAppState.instance;
    final volume = settings.masterVolume * settings.musicVolume;
    final effectsVolume = effectiveUiVolume;
    final scene = _musicScene;
    final busRideActive = _busRideAmbienceActive;
    final inGameMusicEnabled = settings.inGameMusicEnabled;
    final request = (
      _foreground,
      volume,
      effectsVolume,
      scene,
      busRideActive,
      inGameMusicEnabled,
    );
    if (request == _musicRequest) return;
    _musicRequest = request;
    _musicUpdate = _musicUpdate
        .then((_) async {
          if (request != _musicRequest) return;
          if (!_foreground ||
              volume == 0 ||
              (scene.isInGameScene && !inGameMusicEnabled)) {
            if (_music?.state == PlayerState.playing) await _music!.pause();
          } else {
            final player = _music ??= AudioPlayer();
            if (_activeMusicScene != scene || player.source == null) {
              await player.setReleaseMode(ReleaseMode.loop);
              await player.play(
                AssetSource(scene.assetPath),
                volume: volume,
                ctx: _musicContext,
              );
              _activeMusicScene = scene;
            } else {
              await player.setVolume(volume);
              if (player.state != PlayerState.playing) await player.resume();
            }
          }
          await _syncCampusTraffic(
            scene,
            foreground: _foreground,
            volume: effectsVolume,
          );
          await _syncBusRideAmbience(
            active: busRideActive,
            foreground: _foreground,
            volume: effectsVolume,
          );
        })
        .catchError((Object error) async {
          if (_musicRequest == request) _musicRequest = null;
          final player = _music;
          _music = null;
          _activeMusicScene = null;
          await player?.dispose();
          debugPrint('Game music playback failed: $error');
        });
  }

  Future<void> _syncCampusTraffic(
    GameMusicScene scene,
    {required bool foreground, required double volume}
  ) async {
    final player = _ambience;
    if (scene != GameMusicScene.campus || !foreground || volume == 0) {
      if (player?.state == PlayerState.playing) await player!.pause();
      return;
    }

    final ambience = _ambience ??= AudioPlayer();
    if (!_trafficAmbienceLoaded) {
      await ambience.setReleaseMode(ReleaseMode.loop);
      await ambience.play(
        AssetSource('audio/ambience/campus_traffic.wav'),
        volume: volume * 0.18,
        ctx: _ambienceContext,
      );
      _trafficAmbienceLoaded = true;
    } else {
      await ambience.setVolume(volume * 0.18);
      if (ambience.state != PlayerState.playing) await ambience.resume();
    }
  }

  Future<void> _syncBusRideAmbience({
    required bool active,
    required bool foreground,
    required double volume,
  }) async {
    final player = _busRideAmbience;
    if (!active) {
      if (player != null) await player.stop();
      _busRideAmbienceLoaded = false;
      return;
    }

    if (!foreground || volume == 0) {
      if (player?.state == PlayerState.playing) await player!.pause();
      return;
    }

    final busPlayer = _busRideAmbience ??= AudioPlayer();
    try {
      if (!_busRideAmbienceLoaded) {
        await busPlayer.setReleaseMode(ReleaseMode.loop);
        await busPlayer.play(
          AssetSource('audio/ambience/bus_ride.wav'),
          volume: volume * 0.32,
          ctx: _ambienceContext,
        );
        _busRideAmbienceLoaded = true;
      } else {
        await busPlayer.setVolume(volume * 0.32);
        if (busPlayer.state != PlayerState.playing) {
          await busPlayer.resume();
        }
      }
    } catch (error) {
      _busRideAmbienceLoaded = false;
      _busRideAmbience = null;
      await busPlayer.dispose();
      debugPrint('Bus ride ambience playback failed: $error');
    }
  }

  double get effectiveUiVolume =>
      NetTraceAppState.instance.masterVolume *
      NetTraceAppState.instance.sfxVolume;

  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;
    final binding = WidgetsBinding.instance;
    binding.addObserver(this);
    final lifecycleState = binding.lifecycleState;
    _foreground =
        lifecycleState != AppLifecycleState.paused &&
        lifecycleState != AppLifecycleState.detached;
    NetTraceAppState.instance.addListener(_syncMusic);
    _syncMusic();
    try {
      await (_uiClickPool ??= AudioPool.create(
        source: BytesSource(_uiClickWave, mimeType: 'audio/wav'),
        audioContext: _effectContext,
        minPlayers: 1,
        maxPlayers: 4,
      ));
    } catch (error, stackTrace) {
      debugPrint('UI sound initialization failed: $error\n$stackTrace');
    }
  }

  void playUiClick() {
    if (!_initialized) return;
    if (_musicRequest == null) _syncMusic();
    final state = NetTraceAppState.instance;
    if (state.sfxVolume > 0 &&
        (defaultTargetPlatform == TargetPlatform.android ||
            defaultTargetPlatform == TargetPlatform.iOS)) {
      unawaited(
        HapticFeedback.selectionClick().catchError((error, stackTrace) {
          debugPrint('UI haptic feedback failed: $error\n$stackTrace');
        }),
      );
    }

    final volume = effectiveUiVolume;
    if (volume > 0) unawaited(_playUiClick(volume));
  }

  void playShuttleArrival() {
    GameSfx.shuttle.play();
  }

  Future<void> _playUiClick(double volume) async {
    try {
      final pool = await _uiClickPool!;
      await pool.start(volume: volume.clamp(0.0, 1.0));
    } catch (error, stackTrace) {
      debugPrint('UI sound playback failed: $error\n$stackTrace');
    }
  }

  static Uint8List _createUiClickWave() {
    const sampleRate = 22050;
    const durationMs = 48;
    const bytesPerSample = 2;
    final sampleCount = sampleRate * durationMs ~/ 1000;
    final dataLength = sampleCount * bytesPerSample;
    final bytes = Uint8List(44 + dataLength);
    final header = ByteData.sublistView(bytes);

    void writeTag(int offset, String value) {
      for (var index = 0; index < value.length; index++) {
        bytes[offset + index] = value.codeUnitAt(index);
      }
    }

    writeTag(0, 'RIFF');
    header
      ..setUint32(4, 36 + dataLength, Endian.little)
      ..setUint16(20, 1, Endian.little)
      ..setUint16(22, 1, Endian.little)
      ..setUint32(24, sampleRate, Endian.little)
      ..setUint32(28, sampleRate * bytesPerSample, Endian.little)
      ..setUint16(32, bytesPerSample, Endian.little)
      ..setUint16(34, 16, Endian.little)
      ..setUint32(40, dataLength, Endian.little);
    writeTag(8, 'WAVE');
    writeTag(12, 'fmt ');
    header.setUint32(16, 16, Endian.little);
    writeTag(36, 'data');

    for (var index = 0; index < sampleCount; index++) {
      final time = index / sampleRate;
      final progress = index / sampleCount;
      final frequency = 1250 - (550 * progress);
      final phase = 2 * math.pi * frequency * time;
      final envelope = (1 - progress) * math.exp(-28 * time);
      final sample = (math.sin(phase) * envelope * 0.18 * 32767).round();
      header.setInt16(44 + index * bytesPerSample, sample, Endian.little);
    }
    return bytes;
  }
}
