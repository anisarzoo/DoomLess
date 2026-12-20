/// Sealed state representation of the DoomLess Sunset Engine.
sealed class SunsetState {
  const SunsetState();

  /// Normalized progression in `[0.0, 1.0]`.
  double get progress;

  /// Canonical factory preventing boundary mismatches between [SunsetIdle],
  /// [SunsetActive], and [SunsetComplete].
  factory SunsetState.fromProgress(double rawProgress) {
    final clamped = rawProgress.clamp(0.0, 1.0);
    if (clamped <= 0.0005) return const SunsetIdle();
    if (clamped >= 0.9995) return const SunsetComplete();
    return SunsetActive(clamped);
  }
}

/// Engine is outside any active wind-down window.
class SunsetIdle extends SunsetState {
  const SunsetIdle();

  @override
  double get progress => 0.0;

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is SunsetIdle;

  @override
  int get hashCode => 0;

  @override
  String toString() => 'SunsetIdle()';
}

/// Engine is actively progressing through a sunset curve.
class SunsetActive extends SunsetState {
  const SunsetActive(this.progress);

  @override
  final double progress;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! SunsetActive) return false;
    // Compare to 3 decimal places to prevent micro-fluctuation rebuilds.
    return (progress * 1000).round() == (other.progress * 1000).round();
  }

  @override
  int get hashCode => (progress * 1000).round().hashCode;

  @override
  String toString() =>
      'SunsetActive(progress: ${(progress * 100).toStringAsFixed(1)}%)';
}

/// Engine has reached full wind-down intensity.
class SunsetComplete extends SunsetState {
  const SunsetComplete();

  @override
  double get progress => 1.0;

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is SunsetComplete;

  @override
  int get hashCode => 1;

  @override
  String toString() => 'SunsetComplete()';
}
