# Haptic Layer

Manages haptic interventions of the Sunset Engine:
- Subtle double-pulse rhythm every 12 seconds during late wind-down (`progress >= 0.67`), with automatic 45-second idle shutoff when the device is resting untouched.
- Implemented using `VibratorManager` (API 31+) / `VibrationEffect` in `SunsetAccessibilityService.kt`.
