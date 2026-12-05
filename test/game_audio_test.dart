import 'package:flutter_test/flutter_test.dart';
import 'package:nettrace_development/services/game_audio_service.dart';
import 'package:nettrace_development/state/app_state.dart';

void main() {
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
