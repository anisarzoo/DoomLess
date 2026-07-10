import 'dart:math' as math;

class SunsetMath {
  /// Calculates the current progress of the sunset intervention (0.0 to 1.0).
  /// [elapsedMinutes] is the time elapsed since the sunset started.
  /// [totalDurationMinutes] is the total duration of the sunset.
  static double calculateSigmoidProgress(double elapsedMinutes, int totalDurationMinutes) {
    if (elapsedMinutes <= 0) return 0.0;
    if (elapsedMinutes >= totalDurationMinutes) return 1.0;
    
    final k = 9.0 / (totalDurationMinutes > 0 ? totalDurationMinutes : 90);
    final t0 = totalDurationMinutes / 2;
    
    final progress = 1 / (1 + math.exp(-k * (elapsedMinutes - t0)));
    return progress.clamp(0.0, 1.0);
  }

  /// Calculates the progress based on the target bedtime.
  /// [nowMinutes] is current time in minutes since midnight.
  /// [targetMinutes] is bedtime in minutes since midnight.
  /// [sunsetDurationMinutes] is the total duration of the sunset.
  static double calculateProgressFromBedtime({
    required double nowMinutes,
    required double targetMinutes,
    required int sunsetDurationMinutes,
  }) {
    var target = targetMinutes;
    // Handle crossing midnight
    if (target < 12 * 60 && nowMinutes > 12 * 60) {
      target += 24 * 60;
    } else if (nowMinutes < 12 * 60 && target > 12 * 60) {
      target -= 24 * 60;
    }

    final diffMinutes = target - nowMinutes;

    if (diffMinutes <= 0 && diffMinutes > -120) {
      // Up to 2 hours after bedtime, stay at 1.0
      return 1.0;
    } else if (diffMinutes > sunsetDurationMinutes || diffMinutes <= -120) {
      return 0.0;
    } else {
      final elapsed = sunsetDurationMinutes - diffMinutes;
      return calculateSigmoidProgress(elapsed, sunsetDurationMinutes);
    }
  }
}
