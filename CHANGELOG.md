# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [1.3.0] - 2026-12-31

### Added
- **V4-C Moon-Hammock Owl Identity:** Replaced the legacy crescent-and-bars emblem with a custom, ringless, friendly owl resting on a crescent hammock across [brand_mark.svg](assets/svg/brand_mark.svg), adaptive/monochrome Android & iOS launcher icons, splash logo, monochrome notification silhouette, empty-journal SVG, and Play Store `1024×500` feature graphic.
- **Modular Live Mascot (`DoomLessOwl`):** Pure vector Flutter widget (`lib/core/widgets/doomless_owl.dart`) with 7 mood states (`awake`, `yawning`, `midBlink`, `sleeping`, `snoozed`, `morning`, `reading`) and `Reduce Motion` support, wired into Dashboard dial, Sleep Companion breathing orb, Morning Reflection, and Rhythm empty state.
- **Bedside Clock Wake Lock:** Enables Android `FLAG_KEEP_SCREEN_ON` only while inside Bedside Clock Mode and clears it on exit/dispose.
- **Morning Check-In Deep Link:** Tapping the Morning Check-In notification opens `MorningReflectionScreen` reliably on both cold and warm app starts via `consumeInitialRoute` / `onNewIntent`.
- **Balanced Reflection & Journal Control:** Added disrupting tags (`Late caffeine`, `Late meal`, `Stressful day`, `Screen in bed`), dip-aware gentle insights, quick **Reflect on last night** link, and swipe-to-delete with Undo in `RhythmView`.
- **Play Store Screenshot Set:** Captured 8 raw `1280×2856` Pixel 10 Pro screenshots seeded with 23 nights of sample data in `docs/playstore_assets/screenshots/`.

### Fixed
- **Weekend Bedtime Alarm Rollover:** `SunsetScheduler.findNextUpcomingWindow()` resolves overrides using the target night's day of week across day boundaries.
- **Screen-Off Loop Pausing:** `SunsetAccessibilityService` pauses schedule, audio-cap, and heartbeat loops on `ACTION_SCREEN_OFF` and re-syncs cleanly on unlock.
- **Narrow-Screen Layout & Tests:** Fixed `Nightly Journal` / `Reflect on last night` row overflow in `RhythmView`, added `OwlMood.fromProgress` unit test, and updated widget tests for the animated `DoomLessOwl` widget.
- **README Markdownlint Compliance:** Removed inline HTML, converted the screenshot gallery to a Markdown table, and fixed heading/list spacing (`MD022`, `MD032`, `MD033`, `MD036`, `MD041`).

## [1.2.0] - 2026-12-30

### Added
- **Warmth Tone Presets & Max Dim Floor:** Added **Candlelight**, **Deep Amber**, and **Ember Red** tones plus customizable darkness floor (`20%–85%`), stored as `maxDimPercentInt` for exact Dart↔Kotlin fidelity.
- **Inline Curve Preview:** Live sigmoid curve visualization inside Settings updating dynamically with duration, curve personality, and selected warmth swatch.
- **Permission-Free In-App Preview:** Both **30s Demo** and **Live Curve Scrubber** now work immediately inside DoomLess with an in-app overlay tint before enabling Accessibility.
- **Snooze & Countdown:** Added **Snooze 15m / 30m** actions in Dashboard and active Android notification, live `Starts in Xh Ym` countdown across the dial, Home Widget, and Quick Settings Tile, plus gradual morning dawn auto-clear for forgotten manual sessions.
- **Soften Earlier Apps & Breathing Cue:** Reusable searchable app picker supporting both **Exempt Apps** and **Soften Earlier Apps** (`+25%` intensity boost and rate-limited dismissible 2.2s `"Take a slow breath…"` banner).
- **Auto-Logged Nights & Morning Check-In:** Automatically queues completed wind-down nights natively on `ACTION_SUNSET_END` into Drift SQLite, plus an optional Morning Check-In notification (default `8:30 AM`).
- **JSON Import & Portable Backups:** Extracted `journal_backup.dart` with `buildJournalBackupJson`, deduplicated `importJournalBackupJson` (via Android SAF `ACTION_OPEN_DOCUMENT`), and `syncPendingNativeAutoLogs`.
- **Rhythm Hub Upgrades:** Added **30-Day Calm Rhythm** strip and **Evening Habits** per-tag breakdown card, with live refresh on `preferencesRevisionProvider` changes.
- **OEM Reliability & Charging Hint:** Added manufacturer-specific keep-alive instructions (`vivo`, `Xiaomi`, `Oppo`, `OnePlus`, `Samsung`), haptic scrubber phase detents, subtle Bedside Clock charging prompt, and gentle scroll parallax on `WelcomeScreen`.
- **Play Store Readiness:** Added `assets/svg/feature_graphic.svg`, `docs/playstore_assets/feature_graphic.png` (`1024×500`), and `docs/playstore_launch_checklist.md`.

### Changed
- **Live Telemetry Sheet:** Displays active warmth tone label and max dim floor alongside color temperature and audio/interaction metrics.
- **Welcome Onboarding:** Added subtle vertical horizon parallax respecting system Reduce Motion.

### Fixed
- **Cross-Process Double Encoding:** Stored `maxDimPercent` as integer percentage (`maxDimPercentInt`, `20..85`) so native Android reads exact values without Flutter's `SharedPreferences` double prefix.

## [1.1.0] - 2026-07-11
### Added
- Editorial dusk redesign, bespoke SVGs, ringless adaptive/monochrome icons, offline bundled `Fraunces` & `DM Sans` fonts, and looping Vorbis ambient soundscapes.
- Android `AlarmManager` scheduler (`SunsetScheduler`, `SunsetAlarmReceiver`, `SunsetBootReceiver`), Quick Settings Tile, home-screen widget, exempt apps, weekend bedtimes, curve personalities, science telemetry sheet, correlation insights, and JSON export.
- Modernized Circadian Twilight Arc, floating dock, consolidated `RhythmView`, Drift SQLite v2 schema, and Accessibility Service resilience fixes.

## [1.0.0] - 2026-07-01
### Added
- Initial project scaffold with onboarding, settings, dashboard, and native Android `AccessibilityService`.
