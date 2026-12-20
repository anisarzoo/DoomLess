/// Computed cognitive awareness parameters emitted by the Sunset Engine.
///
/// Implements gentle, non-intrusive awareness prompts and optional soft gates
/// that empower the user without force or shame.
class CognitiveParameters {
  const CognitiveParameters({
    required this.isNudgeEligible,
    required this.blurGateIntensity,
    required this.mindfulPrompt,
    required this.isEnabled,
  });

  /// True when the user has progressed deep into sunset (progress >= 0.75)
  final bool isNudgeEligible;

  /// 0.0 (no blur) to 1.0 (subtle background soft-focus)
  final double blurGateIntensity;

  /// Empathetic, supportive reflection prompt
  final String mindfulPrompt;

  final bool isEnabled;

  /// Default baseline
  static const baseline = CognitiveParameters(
    isNudgeEligible: false,
    blurGateIntensity: 0.0,
    mindfulPrompt: '',
    isEnabled: true,
  );

  /// Computes active cognitive parameters from sunset progress [0.0 to 1.0].
  factory CognitiveParameters.fromProgress(
    double progress, {
    bool isEnabled = true,
  }) {
    if (!isEnabled) {
      return const CognitiveParameters(
        isNudgeEligible: false,
        blurGateIntensity: 0.0,
        mindfulPrompt: '',
        isEnabled: false,
      );
    }
    if (progress <= 0.0) return baseline;

    final isEligible = progress >= 0.75;
    final blur = progress > 0.85 ? ((progress - 0.85) / 0.15) * 0.4 : 0.0;

    String prompt = '';
    if (progress >= 0.90) {
      prompt =
          "Your sunset is almost complete. The night is quiet and ready for rest.";
    } else if (progress >= 0.75) {
      prompt = "Notice how your eyes feel. You chose to wind down tonight.";
    } else if (progress >= 0.50) {
      prompt =
          "Halfway through your evening sunset. The world will still be here tomorrow.";
    }

    return CognitiveParameters(
      isNudgeEligible: isEligible,
      blurGateIntensity: blur,
      mindfulPrompt: prompt,
      isEnabled: isEnabled,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CognitiveParameters &&
          runtimeType == other.runtimeType &&
          isNudgeEligible == other.isNudgeEligible &&
          (blurGateIntensity - other.blurGateIntensity).abs() < 0.01 &&
          mindfulPrompt == other.mindfulPrompt &&
          isEnabled == other.isEnabled;

  @override
  int get hashCode => Object.hash(
    isNudgeEligible,
    (blurGateIntensity * 100).round(),
    mindfulPrompt,
    isEnabled,
  );
}
