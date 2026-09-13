sealed class SunsetState {
  const SunsetState();

  double get progress;
}

class SunsetIdle extends SunsetState {
  const SunsetIdle();

  @override
  double get progress => 0.0;

  @override
  bool operator ==(Object other) => identical(this, other) || other is SunsetIdle;

  @override
  int get hashCode => 0;

  @override
  String toString() => 'SunsetIdle()';
}

class SunsetActive extends SunsetState {
  @override
  final double progress;

  const SunsetActive(this.progress);

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! SunsetActive) return false;
    // Compare up to 3 decimal places to prevent micro-fluctuations causing rebuilds
    return (progress * 1000).round() == (other.progress * 1000).round();
  }

  @override
  int get hashCode => (progress * 1000).round().hashCode;

  @override
  String toString() => 'SunsetActive(progress: ${(progress * 100).toStringAsFixed(1)}%)';
}

class SunsetComplete extends SunsetState {
  const SunsetComplete();

  @override
  double get progress => 1.0;

  @override
  bool operator ==(Object other) => identical(this, other) || other is SunsetComplete;

  @override
  int get hashCode => 1;

  @override
  String toString() => 'SunsetComplete()';
}
