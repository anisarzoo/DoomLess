import 'package:doomless/core/constants/sunset_math.dart';

/// Computed interaction parameters emitted by the Sunset Engine.
///
/// Implements the interaction curve transitions specified in AGENTS.md:
/// - Scroll Speed: 1.0x → 0.3x (logarithmic decay)
/// - Touch Delay: 0ms → 200ms (linear increase)
/// - Content Gap: 1.0x → 3.0x (linear increase)
/// - Animation Duration: 1.0x → 2.5x (linear expansion)
class InteractionParameters {
  const InteractionParameters({
    required this.scrollSpeedFactor,
    required this.touchDelayMs,
    required this.contentGapFactor,
    required this.animationDurationFactor,
    required this.isEnabled,
  });

  /// 1.0x (normal speed) down to 0.3x (viscous scrolling)
  final double scrollSpeedFactor;

  /// 0ms up to 200ms touch response dampening
  final int touchDelayMs;

  /// 1.0x up to 3.0x whitespace expansion between content items
  final double contentGapFactor;

  /// 1.0x up to 2.5x time dilation for UI animations
  final double animationDurationFactor;

  final bool isEnabled;

  /// Default baseline (no intervention)
  static const baseline = InteractionParameters(
    scrollSpeedFactor: 1.0,
    touchDelayMs: 0,
    contentGapFactor: 1.0,
    animationDurationFactor: 1.0,
    isEnabled: true,
  );

  /// Computes active parameters from sunset progress [0.0 to 1.0].
  factory InteractionParameters.fromProgress(
    double progress, {
    bool isEnabled = true,
  }) {
    if (!isEnabled) {
      return const InteractionParameters(
        scrollSpeedFactor: 1.0,
        touchDelayMs: 0,
        contentGapFactor: 1.0,
        animationDurationFactor: 1.0,
        isEnabled: false,
      );
    }
    if (progress <= 0.0) return baseline;

    return InteractionParameters(
      scrollSpeedFactor: SunsetMath.interactionScrollSpeed(progress),
      touchDelayMs: SunsetMath.interactionTouchDelayMs(progress),
      contentGapFactor: SunsetMath.interactionContentGap(progress),
      animationDurationFactor: SunsetMath.interactionAnimationDuration(
        progress,
      ),
      isEnabled: isEnabled,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is InteractionParameters &&
          runtimeType == other.runtimeType &&
          (scrollSpeedFactor - other.scrollSpeedFactor).abs() < 0.001 &&
          touchDelayMs == other.touchDelayMs &&
          (contentGapFactor - other.contentGapFactor).abs() < 0.001 &&
          (animationDurationFactor - other.animationDurationFactor).abs() <
              0.001 &&
          isEnabled == other.isEnabled;

  @override
  int get hashCode => Object.hash(
    (scrollSpeedFactor * 100).round(),
    touchDelayMs,
    (contentGapFactor * 100).round(),
    (animationDurationFactor * 100).round(),
    isEnabled,
  );
}
