import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nettrace_development/services/game_audio_service.dart';
import 'package:nettrace_development/state/app_state.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<Uint8List> loadPcmWav(String assetPath) async {
    final file = await rootBundle.load(assetPath);
    final bytes = Uint8List.sublistView(file);
    expect(ascii.decode(bytes.sublist(0, 4)), 'RIFF', reason: assetPath);
    expect(ascii.decode(bytes.sublist(8, 12)), 'WAVE', reason: assetPath);
    expect(file.getUint16(20, Endian.little), 1, reason: assetPath);
    expect(file.getUint32(4, Endian.little) + 8, bytes.length);
    expect(bytes.skip(44).any((sample) => sample != 0), isTrue);
    return bytes;
  }

  int peakLevel(Uint8List bytes) {
    final samples = ByteData.sublistView(bytes);
    var peak = 0;
    for (var offset = 44; offset < bytes.length; offset += 2) {
      final level = samples.getInt16(offset, Endian.little).abs();
      if (level > peak) peak = level;
    }
    return peak;
  }

  test('all scene music is bundled as distinct WAV tracks', () async {
    final recordings = <String>{};
    for (final scene in GameMusicScene.values) {
      final bytes = await loadPcmWav('assets/${scene.assetPath}');
      expect(peakLevel(bytes), greaterThan(12000), reason: scene.name);
      expect(recordings.add(base64Encode(bytes)), isTrue, reason: scene.name);
    }
    await loadPcmWav('assets/audio/ambience/campus_traffic.wav');
    await loadPcmWav('assets/audio/ambience/bus_ride.wav');
  });

  test('scene mapping covers campaign cutscenes and map groups', () {
    expect(
      GameMusicScene.forCutscene('opening'),
      GameMusicScene.openingCutscene,
    );
    expect(
      GameMusicScene.forCutscene('act1_clear'),
      GameMusicScene.act1Cutscene,
    );
    expect(
      GameMusicScene.forCutscene('act3_clear'),
      GameMusicScene.act3Cutscene,
    );
    expect(
      GameMusicScene.forCutscene('act5_clear'),
      GameMusicScene.act5Cutscene,
    );
    expect(GameMusicScene.forCutscene('ending'), GameMusicScene.endingCutscene);

    expect(GameMusicScene.forMapFolder('campus'), GameMusicScene.campus);
    expect(
      GameMusicScene.forMapFolder('rooms/tutorial_white_room'),
      GameMusicScene.whiteRoom,
    );
    expect(
      GameMusicScene.forMapFolder('rooms/it_server_room'),
      GameMusicScene.bsit,
    );
    expect(
      GameMusicScene.forMapFolder('rooms/bfpt_qc_lab'),
      GameMusicScene.bfpt,
    );
    expect(
      GameMusicScene.forMapFolder('rooms/btled_math_lab'),
      GameMusicScene.btled,
    );
    expect(
      GameMusicScene.forMapFolder('rooms/reg_front_counter'),
      GameMusicScene.registrar,
    );
    expect(
      GameMusicScene.forMapFolder('rooms/admin_mailroom'),
      GameMusicScene.admin,
    );
    expect(
      GameMusicScene.forMapFolder('rooms/instr_security_ops'),
      GameMusicScene.instructor,
    );
  });

  test('each gameplay cue has a distinct bundled PCM recording', () async {
    final recordings = <String>{};
    for (final cue in GameSfx.values) {
      final bytes = await loadPcmWav('assets/audio/sfx/${cue.name}.wav');
      expect(recordings.add(base64Encode(bytes)), isTrue, reason: cue.name);
    }
  });

  test('UI sound volume follows master and SFX settings', () {
    final state = NetTraceAppState.instance;
    state
      ..setMasterVolume(0.5)
      ..setSfxVolume(0.4);

    expect(GameAudioService.instance.effectiveUiVolume, 0.2);

    state.setMasterVolume(0);
    expect(GameAudioService.instance.effectiveUiVolume, 0);

    state
      ..setMasterVolume(1)
      ..setSfxVolume(1);
  });
}
