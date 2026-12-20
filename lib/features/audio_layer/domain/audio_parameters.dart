import 'package:doomless/core/constants/sunset_math.dart';

/// Computed audio filtering parameters emitted by the Sunset Engine.
///
/// Implements the acoustic dampening curve specified in AGENTS.md:
/// - Low-pass Cutoff: 20,000 Hz → 2,000 Hz (sigmoid decay)
/// - Volume Ceiling: 100% → 40% (linear decay)
class AudioParameters {
  const AudioParameters({
    required this.lowpassCutoffHz,
    required this.volumeCeiling,
    required this.isEnabled,
  });

  /// 20,000 Hz (full audible spectrum) to 2,000 Hz (deep muffled acoustic warmth)
  final double lowpassCutoffHz;

  /// 1.0 (100% volume ceiling) to 0.40 (40% maximum volume ceiling)
  final double volumeCeiling;

  final bool isEnabled;

  /// Default baseline (unaltered sound)
  static const baseline = AudioParameters(
    lowpassCutoffHz: 20000.0,
    volumeCeiling: 1.0,
    isEnabled: true,
  );

  /// Computes active parameters from sunset progress [0.0 to 1.0].
  factory AudioParameters.fromProgress(
    double progress, {
    bool isEnabled = true,
  }) {
    if (!isEnabled) {
      return const AudioParameters(
        lowpassCutoffHz: 20000.0,
        volumeCeiling: 1.0,
        isEnabled: false,
      );
    }
    if (progress <= 0.0) return baseline;

    return AudioParameters(
      lowpassCutoffHz: SunsetMath.audioLowpassCutoffHz(progress),
      volumeCeiling: SunsetMath.audioVolumeCeiling(progress),
      isEnabled: isEnabled,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AudioParameters &&
          runtimeType == other.runtimeType &&
          (lowpassCutoffHz - other.lowpassCutoffHz).abs() < 10.0 &&
          (volumeCeiling - other.volumeCeiling).abs() < 0.01 &&
          isEnabled == other.isEnabled;

  @override
  int get hashCode => Object.hash(
    lowpassCutoffHz.round(),
    (volumeCeiling * 100).round(),
    isEnabled,
  );
}
