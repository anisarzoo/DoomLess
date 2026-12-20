# Interaction Layer

Manages interaction interventions for the Sunset Engine:
- Smooth in-app `timeDilation` (`1.0x → 2.5x`) driven by `SunsetMath.interactionAnimationDuration` when enabled.
- Rate-limited tactile scroll friction cues in `SunsetAccessibilityService.kt` when `intensity >= 0.35`.
- Note: System-wide `Settings.Global` animation scaling is intentionally not used because it requires `WRITE_SECURE_SETTINGS`.
