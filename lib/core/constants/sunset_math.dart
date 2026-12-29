import 'dart:math' as math;

/// Sigmoid curve personality controlling steepness and midpoint timing.
enum SunsetCurvePreset {
  gentle(
    id: 'gentle',
    label: 'Gentle Drift',
    subtitle: 'Stays bright longer, softens near bedtime',
    steepnessFactor: 8.0,
    midpointRatio: 0.62,
  ),
  balanced(
    id: 'balanced',
    label: 'Balanced',
    subtitle: 'Classic symmetric circadian S-curve',
    steepnessFactor: 9.0,
    midpointRatio: 0.50,
  ),
  earlySoften(
    id: 'early_soften',
    label: 'Early Soften',
    subtitle: 'Begins noticeable dimming sooner',
    steepnessFactor: 8.0,
    midpointRatio: 0.36,
  );

  const SunsetCurvePreset({
    required this.id,
    required this.label,
    required this.subtitle,
    required this.steepnessFactor,
    required this.midpointRatio,
  });

  final String id;
  final String label;
  final String subtitle;
  final double steepnessFactor;
  final double midpointRatio;

  static SunsetCurvePreset fromId(String? id) {
    for (final preset in values) {
      if (preset.id == id) return preset;
    }
    return SunsetCurvePreset.balanced;
  }
}

/// Overlay color-temperature tone preset calibrated for OLED & dark bedrooms.
enum WarmthTone {
  candlelight(
    id: 'candlelight',
    label: 'Candlelight',
    red: 255,
    green: 178,
    blue: 92,
    maxAlpha: 96,
  ),
  amber(
    id: 'amber',
    label: 'Deep Amber',
    red: 255,
    green: 140,
    blue: 0,
    maxAlpha: 115,
  ),
  emberRed(
    id: 'ember_red',
    label: 'Ember Red',
    red: 215,
    green: 58,
    blue: 28,
    maxAlpha: 126,
  );

  const WarmthTone({
    required this.id,
    required this.label,
    required this.red,
    required this.green,
    required this.blue,
    required this.maxAlpha,
  });

  final String id;
  final String label;
  final int red;
  final int green;
  final int blue;
  final int maxAlpha;

  static WarmthTone fromId(String? id) {
    for (final tone in values) {
      if (tone.id == id) return tone;
    }
    return WarmthTone.amber;
  }
}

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

  static const int defaultDurationMinutes = 45;
  static const int minDurationMinutes = 15;
  static const int maxDurationMinutes = 120;
  static const int postBedtimeHoldMinutes = 120;
  static const double heartbeatStartProgress = 0.67;
  static const int reminderLeadMinutes = 30;
  static const double defaultMaxDimPercent = 0.70;
  static const double minMaxDimPercent = 0.20;
  static const double maxMaxDimPercent = 0.85;

  /// Returns true on Friday or Saturday nights (when weekend bedtime applies).
  static bool isWeekendNight(DateTime now) {
    return now.weekday == DateTime.friday || now.weekday == DateTime.saturday;
  }

  /// Calculates normalized sigmoid progress (0.0 to 1.0) for a given elapsed time.
  static double calculateSigmoidProgress(
    double elapsedMinutes,
    int totalDurationMinutes, {
    SunsetCurvePreset preset = SunsetCurvePreset.balanced,
  }) {
    if (elapsedMinutes <= 0) return 0.0;
    if (totalDurationMinutes <= 0 || elapsedMinutes >= totalDurationMinutes) {
      return 1.0;
    }

    final duration = totalDurationMinutes.toDouble();
    final k = preset.steepnessFactor / duration;
    final t0 = duration * preset.midpointRatio;

    double s(double t) => 1.0 / (1.0 + math.exp(-k * (t - t0)));

    final s0 = s(0.0);
    final sT = s(duration);
    final st = s(elapsedMinutes);

    final normalized = (st - s0) / (sT - s0);
    return normalized.clamp(0.0, 1.0);
  }

  /// Calculates sunset progress based on target bedtime and current time.
  static double calculateProgressFromBedtime({
    required double nowMinutes,
    required double targetMinutes,
    required int sunsetDurationMinutes,
    SunsetCurvePreset preset = SunsetCurvePreset.balanced,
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
      return calculateSigmoidProgress(
        elapsed,
        sunsetDurationMinutes,
        preset: preset,
      );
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

  /// Computes minutes until the next sunset window starts, or `null` if inside it.
  static int? minutesUntilSunsetStart({
    required DateTime now,
    required int bedtimeHour,
    required int bedtimeMinute,
    required int sunsetDurationMinutes,
  }) {
    final nowMinutes = now.hour * 60 + now.minute + now.second / 60.0;
    final targetMinutes = bedtimeHour * 60.0 + bedtimeMinute;
    var startOffset =
        minutesUntilBedtime(
          nowMinutes: nowMinutes,
          targetMinutes: targetMinutes,
        ) -
        sunsetDurationMinutes;

    if (startOffset <= 0 &&
        startOffset >= -(sunsetDurationMinutes + postBedtimeHoldMinutes)) {
      return null; // Already inside window
    }
    while (startOffset <= 0) {
      startOffset += 24 * 60;
    }
    return startOffset.round();
  }

  /// Formats a positive minute countdown cleanly (e.g., `"2h 18m"` or `"42m"`).
  static String formatCountdown(int totalMinutes) {
    if (totalMinutes <= 1) return '1m';
    final h = totalMinutes ~/ 60;
    final m = totalMinutes % 60;
    if (h == 0) return '${m}m';
    if (m == 0) return '${h}h';
    return '${h}h ${m}m';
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

  /// Interaction Scroll Speed Factor: 1.0x -> 0.3x.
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
  static double hapticHeartbeatBpm(double progress) {
    final p = progress.clamp(0.0, 1.0);
    if (p < heartbeatStartProgress) return 0.0;
    final factor =
        (p - heartbeatStartProgress) / (1.0 - heartbeatStartProgress);
    return factor * 60.0;
  }
}
