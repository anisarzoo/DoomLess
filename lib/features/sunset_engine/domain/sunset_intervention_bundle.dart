import 'package:doomless/features/visual_layer/domain/visual_parameters.dart';
import 'package:doomless/features/interaction_layer/domain/interaction_parameters.dart';
import 'package:doomless/features/audio_layer/domain/audio_parameters.dart';
import 'package:doomless/features/haptic_layer/domain/haptic_parameters.dart';
import 'package:doomless/features/cognitive_layer/domain/cognitive_parameters.dart';

/// Bundled multi-sensory parameters orchestrated simultaneously across all 5 intervention layers.
class SunsetInterventionBundle {
  const SunsetInterventionBundle({
    required this.progress,
    required this.visual,
    required this.interaction,
    required this.audio,
    required this.haptic,
    required this.cognitive,
  });

  final double progress;
  final VisualParameters visual;
  final InteractionParameters interaction;
  final AudioParameters audio;
  final HapticParameters haptic;
  final CognitiveParameters cognitive;

  /// Default baseline (0% intervention)
  static const baseline = SunsetInterventionBundle(
    progress: 0.0,
    visual: VisualParameters.baseline,
    interaction: InteractionParameters.baseline,
    audio: AudioParameters.baseline,
    haptic: HapticParameters.baseline,
    cognitive: CognitiveParameters.baseline,
  );

  /// Computes the complete bundle given normalized progress and layer enablement flags.
  factory SunsetInterventionBundle.fromProgress(
    double progress, {
    bool visualEnabled = true,
    bool interactionEnabled = true,
    bool audioEnabled = true,
    bool hapticEnabled = true,
    bool cognitiveEnabled = true,
  }) {
    if (progress <= 0.0) return baseline;

    return SunsetInterventionBundle(
      progress: progress,
      visual: VisualParameters.fromProgress(progress, isEnabled: visualEnabled),
      interaction: InteractionParameters.fromProgress(progress, isEnabled: interactionEnabled),
      audio: AudioParameters.fromProgress(progress, isEnabled: audioEnabled),
      haptic: HapticParameters.fromProgress(progress, isEnabled: hapticEnabled),
      cognitive: CognitiveParameters.fromProgress(progress, isEnabled: cognitiveEnabled),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SunsetInterventionBundle &&
          runtimeType == other.runtimeType &&
          (progress - other.progress).abs() < 0.001 &&
          visual == other.visual &&
          interaction == other.interaction &&
          audio == other.audio &&
          haptic == other.haptic &&
          cognitive == other.cognitive;

  @override
  int get hashCode => Object.hash(
        (progress * 100).round(),
        visual,
        interaction,
        audio,
        haptic,
        cognitive,
      );
}
