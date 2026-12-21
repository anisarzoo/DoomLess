import 'dart:async';
import 'dart:math' as math;
import 'package:audioplayers/audioplayers.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:doomless/core/logging/app_logger.dart';

part 'ambient_sound_service.g.dart';

/// Available ambient sleep soundscapes bundled locally in `assets/audio/`.
enum AmbientSound {
  softRain(
    label: 'Soft Rain',
    assetPath: 'audio/soft_rain.ogg',
    iconPath: 'assets/svg/icons/icon_rain.svg',
  ),
  nightBreeze(
    label: 'Night Breeze',
    assetPath: 'audio/night_breeze.ogg',
    iconPath: 'assets/svg/icons/icon_breeze.svg',
  ),
  warmHearth(
    label: 'Warm Hearth',
    assetPath: 'audio/warm_hearth.ogg',
    iconPath: 'assets/svg/icons/icon_hearth.svg',
  );

  const AmbientSound({
    required this.label,
    required this.assetPath,
    required this.iconPath,
  });

  final String label;
  final String assetPath;
  final String iconPath;
}

/// Multi-layer offline ambient soundscape mixer with master volume and
/// smooth logarithmic fade-out sleep timer.
class AmbientSoundService {
  AmbientSoundService({AudioPlayer Function()? playerFactory})
    : _playerFactory = playerFactory ?? AudioPlayer.new;

  final AudioPlayer Function() _playerFactory;
  final Map<AmbientSound, AudioPlayer> _players = {};
  final Set<AmbientSound> _activeSounds = {};

  double _masterVolume = 0.65;
  int _timerMinutes = 0; // 0 = Off
  DateTime? _timerEndsAt;
  Timer? _fadeTimer;
  VoidCallbackLike? onTimerExpired;

  Set<AmbientSound> get activeSounds => Set.unmodifiable(_activeSounds);
  double get masterVolume => _masterVolume;
  int get timerMinutes => _timerMinutes;

  int get remainingSeconds {
    final end = _timerEndsAt;
    if (end == null) return 0;
    return math.max(0, end.difference(DateTime.now()).inSeconds);
  }

  /// Toggles an individual ambient sound layer so multiple tracks can blend.
  Future<void> toggle(AmbientSound sound) async {
    if (_activeSounds.contains(sound)) {
      _activeSounds.remove(sound);
      final player = _players[sound];
      if (player != null) {
        try {
          await player.stop();
        } catch (e) {
          appLogger.d('Error stopping ${sound.name}: $e');
        }
      }
      if (_activeSounds.isEmpty) {
        cancelTimer();
      }
      return;
    }

    _activeSounds.add(sound);
    try {
      final player = _players.putIfAbsent(sound, _playerFactory);
      await player.setReleaseMode(ReleaseMode.loop);
      await player.setVolume(_effectiveLayerVolume());
      await player.play(AssetSource(sound.assetPath));
    } catch (e) {
      appLogger.w('Failed to start ambient sound ${sound.name}: $e');
    }
  }

  /// Updates the master mixer volume across all playing layers.
  Future<void> setMasterVolume(double volume) async {
    _masterVolume = volume.clamp(0.0, 1.0);
    await _applyVolumeFactor(1.0);
  }

  /// Starts or clears the gentle fade-out sleep timer (`0` disables timer).
  void setSleepTimerMinutes(int minutes) {
    _fadeTimer?.cancel();
    _timerMinutes = minutes;
    if (minutes <= 0) {
      _timerEndsAt = null;
      _applyVolumeFactor(1.0);
      return;
    }

    _timerEndsAt = DateTime.now().add(Duration(minutes: minutes));
    _fadeTimer = Timer.periodic(const Duration(seconds: 1), (_) async {
      final left = remainingSeconds;
      if (left <= 0) {
        await stopAll();
        onTimerExpired?.call();
      } else if (left <= 30) {
        // Gentle logarithmic fade-out during final 30 seconds
        final factor = math.log(1.0 + (math.e - 1.0) * (left / 30.0));
        await _applyVolumeFactor(factor.clamp(0.0, 1.0));
      }
    });
  }

  void cancelTimer() {
    _fadeTimer?.cancel();
    _fadeTimer = null;
    _timerMinutes = 0;
    _timerEndsAt = null;
  }

  double _effectiveLayerVolume() {
    final count = math.max(1, _activeSounds.length);
    // Slight headroom reduction when blending multiple tracks
    final blendGain = count == 1 ? 1.0 : (count == 2 ? 0.78 : 0.64);
    return (_masterVolume * blendGain).clamp(0.0, 1.0);
  }

  Future<void> _applyVolumeFactor(double factor) async {
    final vol = (_effectiveLayerVolume() * factor).clamp(0.0, 1.0);
    for (final sound in _activeSounds) {
      try {
        await _players[sound]?.setVolume(vol);
      } catch (e) {
        appLogger.d('Error updating volume for ${sound.name}: $e');
      }
    }
  }

  /// Stops all active ambient layers and clears the sleep timer.
  Future<void> stopAll() async {
    cancelTimer();
    _activeSounds.clear();
    for (final player in _players.values) {
      try {
        await player.stop();
      } catch (e) {
        appLogger.d('Error stopping player: $e');
      }
    }
  }

  /// Releases all audio player instances.
  Future<void> dispose() async {
    cancelTimer();
    _activeSounds.clear();
    for (final player in _players.values) {
      try {
        await player.dispose();
      } catch (e) {
        appLogger.d('Error disposing player: $e');
      }
    }
    _players.clear();
  }
}

typedef VoidCallbackLike = void Function();

@Riverpod(keepAlive: true)
AmbientSoundService ambientSoundService(Ref ref) {
  final service = AmbientSoundService();
  ref.onDispose(service.dispose);
  return service;
}
