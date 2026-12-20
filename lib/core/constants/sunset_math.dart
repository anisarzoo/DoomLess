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
  const SunsetMath._();

  /// Default wind-down duration in minutes (balances fast perceived value with gentle decay).
  static const int defaultDurationMinutes = 45;

  /// Minimum user-selectable wind-down duration in minutes.
  static const int minDurationMinutes = 15;

  /// Maximum user-selectable wind-down duration in minutes.
  static const int maxDurationMinutes = 120;

  /// Post-bedtime grace window during which sunset remains at 100%.
  static const int postBedtimeHoldMinutes = 120;

  /// Progress threshold where subtle heartbeat haptic feedback begins.
  static const double heartbeatStartProgress = 0.67;

  /// Minutes before sunset starts when the gentle advance reminder fires.
  static const int reminderLeadMinutes = 30;

  /// Calculates the normalized sigmoid progress (0.0 to 1.0) for a given elapsed time.
  ///
  /// Formula:
  ///   `s(t) = 1 / (1 + exp(-k * (t - t0)))`
  ///   `S_norm(t) = (s(t) - s(0)) / (s(T) - s(0))`
  ///
  /// Where `t0 = T / 2` and `k = 9.0 / T`.
  static double calculateSigmoidProgress(
    double elapsedMinutes,
    int totalDurationMinutes,
  ) {
    if (elapsedMinutes <= 0) return 0.0;
    if (totalDurationMinutes <= 0 || elapsedMinutes >= totalDurationMinutes) {
      return 1.0;
    }

    final duration = totalDurationMinutes.toDouble();
    final k = 9.0 / duration;
    final t0 = duration / 2.0;

    double s(double t) => 1.0 / (1.0 + math.exp(-k * (t - t0)));

    final s0 = s(0.0);
    final sT = s(duration);
    final st = s(elapsedMinutes);

    final normalized = (st - s0) / (sT - s0);
    return normalized.clamp(0.0, 1.0);
  }

  /// Calculates sunset progress based on target bedtime and current time.
  ///
  /// [nowMinutes] is current time in minutes since midnight.
  /// [targetMinutes] is bedtime in minutes since midnight.
  /// [sunsetDurationMinutes] is the wind-down window length in minutes.
  static double calculateProgressFromBedtime({
    required double nowMinutes,
    required double targetMinutes,
    required int sunsetDurationMinutes,
  }) {
    final diffMinutes = minutesUntilBedtime(
      nowMinutes: nowMinutes,
      targetMinutes: targetMinutes,
    );

    if (diffMinutes <= 0 && diffMinutes > -postBedtimeHoldMinutes) {
      return 1.0;
    } else if (diffMinutes > sunsetDurationMinutes ||
        diffMinutes <= -postBedtimeHoldMinutes) {
      return 0.0;
    } else {
      final elapsed = sunsetDurationMinutes - diffMinutes;
      return calculateSigmoidProgress(elapsed, sunsetDurationMinutes);
    }
  }

  /// Computes signed minutes from [nowMinutes] to [targetMinutes], wrapping across midnight.
  static double minutesUntilBedtime({
    required double nowMinutes,
    required double targetMinutes,
  }) {
    var target = targetMinutes;
    if (target < 12 * 60 && nowMinutes > 12 * 60) {
      target += 24 * 60;
    } else if (nowMinutes < 12 * 60 && target > 12 * 60) {
      target -= 24 * 60;
    }
    return target - nowMinutes;
  }

  /// Computes the DateTime when the current or next active sunset window ends.
  static DateTime currentWindowEnd({
    required DateTime now,
    required int bedtimeHour,
    required int bedtimeMinute,
  }) {
    final nowMinutes = now.hour * 60 + now.minute + now.second / 60.0;
    final targetMinutes = bedtimeHour * 60.0 + bedtimeMinute;
    final diffMinutes = minutesUntilBedtime(
      nowMinutes: nowMinutes,
      targetMinutes: targetMinutes,
    );
    final endOffsetSeconds = ((diffMinutes + postBedtimeHoldMinutes) * 60)
        .round();
    return now.add(Duration(seconds: math.max(0, endOffsetSeconds)));
  }

  // ===========================================================================
  // Multi-Sensory Parameter Curves
  //
  // Note: When driven by normalized sigmoid `progress`, mapping functions below
  // transition monotonically along that S-curve in clock time.
  // ===========================================================================

  /// Visual Saturation: 1.0 (full color) -> 0.0 (monochrome).
  static double visualSaturation(double progress) {
    final p = progress.clamp(0.0, 1.0);
    return (1.0 - p).clamp(0.0, 1.0);
  }

  /// Visual Warmth (Color Temperature): 6500K -> 1800K.
  static double visualWarmthKelvin(double progress) {
    final p = progress.clamp(0.0, 1.0);
    return 6500.0 - (p * (6500.0 - 1800.0));
  }

  /// Visual Brightness: 1.0 (100%) -> 0.15 (15%).
  static double visualBrightness(double progress) {
    final p = progress.clamp(0.0, 1.0);
    return 1.0 - (p * 0.85);
  }

  /// Visual Contrast: 1.0 (100%) -> 0.70 (70%).
  static double visualContrast(double progress) {
    final p = progress.clamp(0.0, 1.0);
    return 1.0 - (p * 0.30);
  }

  /// Interaction Scroll Speed Factor: 1.0x -> 0.3x (logarithmic decay on progress).
  ///
  /// `f(p) = 1.0 - 0.7 * ln(1 + (e - 1) * p)`
  static double interactionScrollSpeed(double progress) {
    final p = progress.clamp(0.0, 1.0);
    final logScale = math.log(1.0 + (math.e - 1.0) * p);
    return (1.0 - (0.7 * logScale)).clamp(0.3, 1.0);
  }

  /// Interaction Touch Delay: 0ms -> 200ms.
  static int interactionTouchDelayMs(double progress) {
    final p = progress.clamp(0.0, 1.0);
    return (p * 200).round();
  }

  /// Interaction Content Gap Factor: 1.0x -> 3.0x.
  static double interactionContentGap(double progress) {
    final p = progress.clamp(0.0, 1.0);
    return 1.0 + (p * 2.0);
  }

  /// Interaction Animation Duration Factor: 1.0x -> 2.5x.
  static double interactionAnimationDuration(double progress) {
    final p = progress.clamp(0.0, 1.0);
    return 1.0 + (p * 1.5);
  }

  /// Audio Low-pass Filter Cutoff: 20,000 Hz -> 2,000 Hz.
  static double audioLowpassCutoffHz(double progress) {
    final p = progress.clamp(0.0, 1.0);
    return 20000.0 - (p * 18000.0);
  }

  /// Audio Volume Ceiling: 1.0 (100%) -> 0.40 (40%).
  static double audioVolumeCeiling(double progress) {
    final p = progress.clamp(0.0, 1.0);
    return 1.0 - (p * 0.60);
  }

  /// Haptic Heartbeat target BPM: 0 -> 60 BPM (ramps up from [heartbeatStartProgress]).
  ///
  /// Note: On Android hardware, pulses are deliberately spaced to a gentle 12-second
  /// double-pulse rhythm so the phone feels calming rather than buzzing continuously.
  static double hapticHeartbeatBpm(double progress) {
    final p = progress.clamp(0.0, 1.0);
    if (p < heartbeatStartProgress) return 0.0;
    final factor =
        (p - heartbeatStartProgress) / (1.0 - heartbeatStartProgress);
    return factor * 60.0;
  }
}
