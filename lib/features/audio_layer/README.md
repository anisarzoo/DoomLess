# Audio Layer

Manages audio interventions of the Sunset Engine:
- Linear media (`STREAM_MUSIC`) volume ceiling (`100% → 40%`) enforced by `SunsetAccessibilityService.kt` when the Audio Layer toggle is enabled.
- Preferences and toggle state are managed via `SettingsScreen` and `PreferencesRepository`.
