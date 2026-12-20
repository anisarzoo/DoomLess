import 'package:doomless/core/constants/sunset_math.dart';

/// Computed tactile haptic parameters emitted by the Sunset Engine.
///
/// Implements the biofeedback calming rhythm specified in AGENTS.md:
/// - Heartbeat: off → 60 BPM (gradually fades in during the final 30m / 33% of sunset)
class HapticParameters {
  const HapticParameters({
    required this.heartbeatBpm,
    required this.isActive,
    required this.isEnabled,
  });

  /// 0.0 to 60.0 BPM (1 pulse per second resting rhythm)
  final double heartbeatBpm;

  /// True when heartbeat rhythm is active
  final bool isActive;

  final bool isEnabled;

  /// Default baseline (no haptic pulsation)
  static const baseline = HapticParameters(
    heartbeatBpm: 0.0,
    isActive: false,
    isEnabled: true,
  );

  /// Computes active parameters from sunset progress [0.0 to 1.0].
  factory HapticParameters.fromProgress(
    double progress, {
    bool isEnabled = true,
  }) {
    if (!isEnabled) {
      return const HapticParameters(
        heartbeatBpm: 0.0,
        isActive: false,
        isEnabled: false,
      );
    }
    if (progress <= 0.0) return baseline;

    final bpm = SunsetMath.hapticHeartbeatBpm(progress);
    return HapticParameters(
      heartbeatBpm: bpm,
      isActive: bpm > 0.0,
      isEnabled: isEnabled,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is HapticParameters &&
          runtimeType == other.runtimeType &&
          (heartbeatBpm - other.heartbeatBpm).abs() < 0.1 &&
          isActive == other.isActive &&
          isEnabled == other.isEnabled;

  @override
  int get hashCode => Object.hash(heartbeatBpm.round(), isActive, isEnabled);
}
