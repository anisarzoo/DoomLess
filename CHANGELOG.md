# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added
- **Editorial Dusk Redesign & Bespoke SVGs:** Complete visual overhaul with borderless `TonalSurface` elevation, `DuskCanvas` layered atmospheric backdrops, `HairlineDivider`, custom `QuietSwitch`, architectural 60-tick `HorizonDialPainter`, and 100% custom vector artwork in `assets/svg/` (`app_logo`, `app_icon_fg`, `app_icon_bg`, `app_icon_mono`, `brand_mark`, `welcome_horizon`, `bedtime_moon`, `permissions_shield`, `morning_dawn`, `empty_journal`, `sleep_horizon`).
- **Ringless Adaptive & Monochrome App Icons:** Clean crescent-and-horizon emblem with no enclosing ring or square, configured for Android adaptive and Android 13+ themed monochrome icons plus matching native splash vector (`ic_splash_logo.xml`).
- **Offline Ambient Audio:** Real looping Vorbis soundscapes (*Soft Rain*, *Night Breeze*, *Warm Hearth*) via `audioplayers` in Sleep Companion.
- **Android `AlarmManager` Scheduler:** Battery-efficient `SunsetScheduler`, `SunsetAlarmReceiver`, and `SunsetBootReceiver` replacing the 2-second polling foreground service.
- **Bedtime Advance Notice:** Real scheduled local notification 30 minutes before sunset begins with Android 13+ runtime `POST_NOTIFICATIONS` permission handling.
- **Data & Privacy Controls:** On-device "Clear All Local Data" action in Settings with confirmation dialog.
- **Pause Tonight (Non-Destructive Skip):** Stopping an active sunset (manual or scheduled) pauses only tonight's window without clearing the saved bedtime target.
- **Offline Fonts & Optimized Assets:** Bundled static `Fraunces` and `DM Sans` fonts and converted `welcome_bg` to WebP (~15 KB).
- **Monochrome Notification Icon:** Added `ic_stat_sunset` vector drawable for Android status bar compliance.

### Changed
- **Sunset Duration Standardization:** Standardized default wind-down duration to **45 minutes** (adjustable **15–120 minutes**) across engine, scheduler, onboarding, settings, and documentation.
- **4-7-8 Breathing Cadence:** Updated Sleep Companion breathing orb to true 19-second cycle (`4s` inhale, `7s` hold, `8s` exhale).
- **Dashboard Modularization:** Extracted `CircadianArcCard`, `FloatingDock`, and `showAccessibilityGuidanceSheet`; consumed `sunsetInterventionBundleProvider` for live cognitive prompts.
- **Design System Polish:** Replaced filled icons with outlined rounded icons, ensured `SafeArea` insets for the floating dock, and made onboarding/reflection/companion layouts scrollable.
- **Removed Unused/Obsolete Dependencies:** Removed `flutter_background_service`, `flutter_local_notifications`, `google_fonts`, `vibration`, `cupertino_icons`, `path_provider`, and `path`; removed unused `android/app/google-services.json`.

### Fixed
- **Background Overlay Updates:** Persisted `sunset_intensity` before attempting MethodChannel IPC so updates succeed even when headless or before service bind.
- **Double-Prefixed Toggle Keys:** Removed redundant `flutter.` prefix in `AccessibilityChannel.syncToggles`.
- **Native Service Runnable Ordering:** Updated `currentIntensity` before scheduling loops and prevented repeated intensity ticks from resetting the 12-second heartbeat timer.
- **Visual Layer Toggle & Auto-Sunset Toggle:** Honored `flutter.moduleVisual` natively in `SunsetAccessibilityService` and `isAutoSunsetEnabled` in foreground `SunsetEngine`.
- **Android Policy & Release Hygiene:** Removed `canRetrieveWindowContent`, `flagRequestFilterKeyEvents`, `SYSTEM_ALERT_WINDOW`, and `foregroundServiceType="dataSync"`; fixed `launch_background.xml` (v21), app label casing (`DoomLess`), and exact `ComponentName` check in `MainActivity.kt`.
- **Data Integrity Bugs:** Deduplicated `SleepLog` writes using actual elapsed wind-down duration, prevented `MorningReflectionScreen` from fabricating 45m or overwriting older logs, and fixed calendar-day math in `RhythmView`.

## [1.1.0] - 2026-07-11
### Added
- Modernized UI with Circadian Twilight Arc, floating glass dock, and consolidated `RhythmView`.
- Drift SQLite sleep journal with v2 schema (`rating`, `factors`).
- 30-second sunset preview mode and 12-second heartbeat rhythm with 45-second idle shutoff.

## [1.0.0] - 2026-07-01
### Added
- Initial project scaffold with onboarding, settings, dashboard, and native Android `AccessibilityService`.
