import 'dart:async';
import 'dart:math' as math;
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:doomless/features/settings/data/preferences_repository.dart';
import 'package:doomless/platform/android/accessibility_channel.dart';

part 'sunset_provider.g.dart';

@riverpod
class SunsetEngine extends _$SunsetEngine {
  Timer? _timer;

  @override
  double build() {
    _startTimer();

    ref.onDispose(() {
      _timer?.cancel();
    });

    return _calculateProgress();
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      final progress = _calculateProgress();
      if (state != progress) {
        state = progress;
      }
    });
  }

  double _calculateProgress() {
    final prefs = ref.read(preferencesRepositoryProvider);
    final now = DateTime.now();
    final durationMinutes = prefs.sunsetDurationMinutes;

    if (prefs.isManualSunsetActive) {
      final startTime = prefs.getManualSunsetStartTime();
      if (startTime != null) {
        final elapsedMinutes = now.difference(startTime).inSeconds / 60.0;
        
        if (elapsedMinutes <= 0) return 0.0;
        if (elapsedMinutes >= durationMinutes) return 1.0;
        
        final k = 0.1;
        final t0 = durationMinutes / 2;
        final t = elapsedMinutes;
        
        final progress = 1 / (1 + math.exp(-k * (t - t0)));
        return progress.clamp(0.0, 1.0);
      }
    }

    final bedtime = prefs.getBedtime();
    if (bedtime == null) {
      AccessibilityChannel.setSunsetIntensity(0.0);
      return 0.0;
    }

    final nowMinutes = now.hour * 60 + now.minute + now.second / 60.0;
    var targetMinutes = bedtime.hour * 60.0 + bedtime.minute;

    // Handle crossing midnight
    if (targetMinutes < 12 * 60 && nowMinutes > 12 * 60) {
      targetMinutes += 24 * 60;
    } else if (nowMinutes < 12 * 60 && targetMinutes > 12 * 60) {
      targetMinutes -= 24 * 60;
    }

    final diffMinutes = targetMinutes - nowMinutes;

    if (diffMinutes <= 0 && diffMinutes > -120) {
      // Up to 2 hours after bedtime, stay at 1.0
      return 1.0;
    } else if (diffMinutes > durationMinutes || diffMinutes <= -120) {
      return 0.0;
    } else {
      final k = 0.1;
      final t0 = durationMinutes / 2;
      final t = durationMinutes - diffMinutes;

      final progress = 1 / (1 + math.exp(-k * (t - t0)));
      return progress.clamp(0.0, 1.0);
    }
  }

  void setProgress(double progress) {
    if (progress >= 0.0 && progress <= 1.0) {
      state = progress;
    }
  }

  Future<void> startManualSunset() async {
    await ref.read(preferencesRepositoryProvider).startManualSunset();
    state = _calculateProgress();
    _startTimer();
  }

  Future<void> stopManualSunset() async {
    await ref.read(preferencesRepositoryProvider).stopManualSunset();
    state = _calculateProgress();
  }

  void stopSunset() {
    _timer?.cancel();
    state = 0.0;
  }
}
