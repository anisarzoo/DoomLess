sealed class SunsetState {
  const SunsetState();
  
  double get progress;
}

class SunsetIdle extends SunsetState {
  const SunsetIdle();
  
  @override
  double get progress => 0.0;
}

class SunsetActive extends SunsetState {
  @override
  final double progress;
  
  const SunsetActive(this.progress);
}

class SunsetComplete extends SunsetState {
  const SunsetComplete();
  
  @override
  double get progress => 1.0;
}
