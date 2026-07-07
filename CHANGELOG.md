# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added
- **Sunset Engine Core:** Centralized `SunsetMath` for sigmoid curve calculations.
- **State Modeling:** Refactored `SunsetEngine` to use a `sealed class` (`SunsetState`) containing `SunsetIdle`, `SunsetActive`, and `SunsetComplete`.
- **Database:** Integrated Drift and created `SleepLogs` table to persist sleep data.
- **Morning Reflection:** Screen now reads actual user wind-down duration from the Drift database rather than displaying hardcoded placeholders.
- **Dashboard UI:** Added a sparkline summary card to display the duration of the last successful sunset.
- **Settings UI:** Added a slider in the Settings screen to adjust the sunset duration (30 - 120 minutes).

### Changed
- **Architecture:** Restructured features towards Clean Architecture (added `domain` models).
- **Design System:** Replaced `Plus Jakarta Sans` with `DM Sans` to comply with design specs. 
- **Animation:** Updated various `Curves.easeOut` animations to use the spec-compliant `Curves.easeInOutCubic`.
- **Visuals:** Replaced instances of pure `Colors.black` with `ColorTokens.background`.

### Fixed
- **Testing:** Fixed the broken `widget_test.dart` and mocked `SharedPreferences` for reliable app boot smoke tests.
- **Background Service:** Background service now shares the centralized `SunsetMath` instead of duplicating logic.

## [1.0.0] - 2026-07-01
### Added
- Initial project scaffold.
- Onboarding, Settings, and basic Dashboard UI.
- Native Android AccessibilityService for visual dimming, interaction stutter, volume capping, and haptic heartbeat.
