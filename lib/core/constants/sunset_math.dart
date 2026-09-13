import 'dart:math' as math;

/// Mathematical and circadian biology formulas governing the DoomLess Sunset Engine.
///
/// References:
/// - Czeisler, C. A., et al. (1999). Stability, precision, and near-24-hour period of the human circadian pacemaker.
///   *Science*, 284(5423), 2177-2181.
/// - Gooley, J. J., et al. (2011). Exposure to room light before bedtime suppresses melatonin onset and shortens melatonin duration in humans.
///   *The Journal of Clinical Endocrinology & Metabolism*, 96(3), E463-E472.
/// - Cajochen, C., et al. (2005). High sensitivity of human melatonin, alertness, thermoregulation, and heart rate to short wavelength light.
///   *The Journal of Clinical Endocrinology & Metabolism*, 90(3), 1311-1316.
class SunsetMath {
  /// Calculates the normalized sigmoid progress (0.0 to 1.0) for a given elapsed time.
  ///
  /// Mathematical formula:
  ///   s(t) = 1 / (1 + exp(-k * (t - t0)))
  /// Normalized formula:
  ///   S_norm(t) = (s(t) - s(0)) / (s(T) - s(0))
  ///
  /// Where:
  /// - [elapsedMinutes] = t
  /// - [totalDurationMinutes] = T
  /// - t0 = T / 2 (inflection point)
  /// - k = 9.0 / T (sigmoid steepness)
  static double calculateSigmoidProgress(double elapsedMinutes, int totalDurationMinutes) {
    if (elapsedMinutes <= 0) return 0.0;
    if (elapsedMinutes >= totalDurationMinutes) return 1.0;
    if (totalDurationMinutes <= 0) return 1.0;

    final duration = totalDurationMinutes.toDouble();
    final k = 9.0 / duration;
    final t0 = duration / 2.0;

    // Unnormalized sigmoid
    double s(double t) => 1.0 / (1.0 + math.exp(-k * (t - t0)));

    final s0 = s(0.0);
    final sT = s(duration);
    final st = s(elapsedMinutes);

    final normalized = (st - s0) / (sT - s0);
    return normalized.clamp(0.0, 1.0);
  }

  /// Calculates the sunset progress based on target bedtime and current time.
  ///
  /// [nowMinutes] is current time in minutes since midnight.
  /// [targetMinutes] is bedtime in minutes since midnight.
  /// [sunsetDurationMinutes] is the total duration of the wind-down window.
  static double calculateProgressFromBedtime({
    required double nowMinutes,
    required double targetMinutes,
    required int sunsetDurationMinutes,
  }) {
    var target = targetMinutes;
    // Handle crossing midnight (e.g. now = 23:30, target = 00:30, or now = 00:15, target = 23:45)
    if (target < 12 * 60 && nowMinutes > 12 * 60) {
      target += 24 * 60;
    } else if (nowMinutes < 12 * 60 && target > 12 * 60) {
      target -= 24 * 60;
    }

    final diffMinutes = target - nowMinutes;

    if (diffMinutes <= 0 && diffMinutes > -120) {
      // Within 2 hours after bedtime, maintain complete sunset
      return 1.0;
    } else if (diffMinutes > sunsetDurationMinutes || diffMinutes <= -120) {
      // Outside the active sunset window
      return 0.0;
    } else {
      final elapsed = sunsetDurationMinutes - diffMinutes;
      return calculateSigmoidProgress(elapsed, sunsetDurationMinutes);
    }
  }

  // ===========================================================================
  // Multi-Sensory Parameter Curves (AGENTS.md Specification)
  // ===========================================================================

  /// Visual Saturation: 100% → 0% (sigmoid decay)
  static double visualSaturation(double progress) {
    final p = progress.clamp(0.0, 1.0);
    return (1.0 - p).clamp(0.0, 1.0);
  }

  /// Visual Warmth (Color Temperature): 6500K → 1800K (linear decay)
  static double visualWarmthKelvin(double progress) {
    final p = progress.clamp(0.0, 1.0);
    return 6500.0 - (p * (6500.0 - 1800.0));
  }

  /// Visual Brightness: 100% → 15% (sigmoid decay)
  static double visualBrightness(double progress) {
    final p = progress.clamp(0.0, 1.0);
    return 1.0 - (p * 0.85);
  }

  /// Visual Contrast: 100% → 70% (linear decay)
  static double visualContrast(double progress) {
    final p = progress.clamp(0.0, 1.0);
    return 1.0 - (p * 0.30);
  }

  /// Interaction Scroll Speed Factor: 1.0x → 0.3x (logarithmic decay)
  ///
  /// f(p) = 1.0 - 0.7 * log(1 + (e - 1) * p)
  static double interactionScrollSpeed(double progress) {
    final p = progress.clamp(0.0, 1.0);
    final logScale = math.log(1.0 + (math.e - 1.0) * p);
    return (1.0 - (0.7 * logScale)).clamp(0.3, 1.0);
  }

  /// Interaction Touch Delay: 0ms → 200ms (linear increase)
  static int interactionTouchDelayMs(double progress) {
    final p = progress.clamp(0.0, 1.0);
    return (p * 200).round();
  }

  /// Interaction Content Gap Factor: 1.0x → 3.0x (linear increase)
  static double interactionContentGap(double progress) {
    final p = progress.clamp(0.0, 1.0);
    return 1.0 + (p * 2.0);
  }

  /// Interaction Animation Duration Factor: 1.0x → 2.5x (linear expansion)
  static double interactionAnimationDuration(double progress) {
    final p = progress.clamp(0.0, 1.0);
    return 1.0 + (p * 1.5);
  }

  /// Audio Lowpass Filter Cutoff: 20,000 Hz → 2,000 Hz (sigmoid decay)
  static double audioLowpassCutoffHz(double progress) {
    final p = progress.clamp(0.0, 1.0);
    return 20000.0 - (p * 18000.0);
  }

  /// Audio Volume Ceiling: 100% → 40% (linear decay)
  static double audioVolumeCeiling(double progress) {
    final p = progress.clamp(0.0, 1.0);
    return 1.0 - (p * 0.60);
  }

  /// Haptic Heartbeat BPM: Off → 60 BPM (activates during final 33% of sunset)
  static double hapticHeartbeatBpm(double progress) {
    final p = progress.clamp(0.0, 1.0);
    if (p < 0.67) return 0.0;
    // Fade in linearly from 0.67 to 1.0
    final factor = (p - 0.67) / 0.33;
    return factor * 60.0;
  }
}
