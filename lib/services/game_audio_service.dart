import 'dart:async';
import 'dart:math' as math;

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:nettrace_development/state/app_state.dart';

class GameAudioService {
  GameAudioService._();

  static final GameAudioService instance = GameAudioService._();
  static final Uint8List _uiClickWave = _createUiClickWave();

  Future<AudioPool>? _uiClickPool;
  bool _initialized = false;

  double get effectiveUiVolume =>
      NetTraceAppState.instance.masterVolume *
      NetTraceAppState.instance.sfxVolume;

  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;
    try {
      await (_uiClickPool ??= AudioPool.create(
        source: BytesSource(_uiClickWave, mimeType: 'audio/wav'),
        minPlayers: 1,
        maxPlayers: 4,
      ));
    } catch (error, stackTrace) {
      debugPrint('UI sound initialization failed: $error\n$stackTrace');
    }
  }

  void playUiClick() {
    if (!_initialized) return;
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
