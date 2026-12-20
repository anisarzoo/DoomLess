import 'package:audioplayers/audioplayers.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:doomless/core/logging/app_logger.dart';

part 'ambient_sound_service.g.dart';

/// Available ambient sleep soundscapes bundled locally in `assets/audio/`.
enum AmbientSound {
  off(label: 'Sound Off', assetPath: null),
  softRain(label: 'Soft Rain', assetPath: 'audio/soft_rain.ogg'),
  nightBreeze(label: 'Night Breeze', assetPath: 'audio/night_breeze.ogg'),
  warmHearth(label: 'Warm Hearth', assetPath: 'audio/warm_hearth.ogg');

  const AmbientSound({required this.label, required this.assetPath});

  final String label;
  final String? assetPath;
}

/// Manages seamless looping offline ambient audio playback for Sleep Companion.
class AmbientSoundService {
  AmbientSoundService({AudioPlayer? player})
    : _player = player ?? AudioPlayer();

  final AudioPlayer _player;
  AmbientSound _current = AmbientSound.off;

  AmbientSound get current => _current;

  /// Selects and plays [sound] in a continuous loop, or stops if [AmbientSound.off].
  Future<void> play(AmbientSound sound, {double volume = 0.65}) async {
    _current = sound;
    try {
      await _player.stop();
      final assetPath = sound.assetPath;
      if (assetPath == null) return;

      await _player.setReleaseMode(ReleaseMode.loop);
      await _player.setVolume(volume.clamp(0.0, 1.0));
      await _player.play(AssetSource(assetPath));
    } catch (e) {
      appLogger.w('Failed to play ambient sound ${sound.name}: $e');
    }
  }

  /// Stops ambient playback immediately.
  Future<void> stop() async {
    _current = AmbientSound.off;
    try {
      await _player.stop();
    } catch (e) {
      appLogger.d('Error stopping ambient sound: $e');
    }
  }

  /// Releases underlying audio resources.
  Future<void> dispose() async {
    try {
      await _player.dispose();
    } catch (e) {
      appLogger.d('Error disposing ambient sound player: $e');
    }
  }
}

/// Provides a managed [AmbientSoundService] disposed with its container.
@Riverpod(keepAlive: true)
AmbientSoundService ambientSoundService(Ref ref) {
  final service = AmbientSoundService();
  ref.onDispose(service.dispose);
  return service;
}
