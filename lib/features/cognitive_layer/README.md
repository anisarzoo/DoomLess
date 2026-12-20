# Cognitive Layer

Manages cognitive interventions of the Sunset Engine:
- Mindful evening prompts computed via `CognitiveParameters` / `sunsetInterventionBundleProvider` and displayed on `CircadianArcCard`.
- Transitions into `SleepCompanionScreen` when `progress >= 1.0` and the Cognitive Layer toggle is enabled.
