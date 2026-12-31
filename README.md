# DoomLess

Digital Sleep-Readiness Companion — Flutter & Dart · Riverpod · Drift (SQLite) · Android 10+

> *Gradually softens your phone before bedtime — without hard lockouts or time restrictions.*

---

## Screenshots

| Tonight (Daylight) | Sunset Engine (69% Twilight) | Sleep Rhythm | Preferences |
| :---: | :---: | :---: | :---: |
| ![Tonight Dashboard — Daylight](assets/screenshots/tonight-daylight.png) | ![Sunset Engine — 69% Twilight Wind-Down](assets/screenshots/sunset-twilight.png) | ![Sleep Rhythm & Nightly Journal](assets/screenshots/rhythm.png) | ![Sunset Curve & Preferences](assets/screenshots/settings.png) |

---

## Core Philosophy

Most screen-time limiters rely on abrupt lockouts, artificial friction, and guilt-inducing notifications.

**DoomLess takes a gentler approach:** leading up to your target bedtime, the **Sunset Engine** follows a normalized sigmoid curve (default **45 minutes**, adjustable **15–120 minutes**) to gradually warm and dim your screen, introduce gentle tactile scroll friction, cap loud media volume, and ease into a bedside Sleep Companion. You stay in complete control — snooze, exempt apps, customize warmth tones, or pause tonight at any time.

---

## Features & Sensory Layers (Android 10+)

### 1. Visual Layer

- **Warmth Tones & Max Dim Floor:** Choose **Candlelight**, **Deep Amber**, or **Ember Red** alongside a customizable darkness floor (`20%–85%`), rendered smoothly over Android `TYPE_ACCESSIBILITY_OVERLAY`.
- **In-App Preview Mode:** Try the **30s Demo** or **Live Curve Scrubber** immediately inside the app — even before enabling Accessibility.

### 2. Interaction Layer

- **Scroll Friction & Pacing:** Rate-limited gentle tactile ticks above 35% intensity, plus smooth in-app animation pacing (`1.0x → 2.5x`) and haptic scrubber phase detents.
- **Per-App Profiles:** **Exempt Apps** fade interventions out for essentials (Phone, Camera, Maps, Banking); **Soften Earlier Apps** add a gentle `+25%` boost and occasional dismissible slow-breath cue.

### 3. Audio Layer

- **Volume Ceiling:** Gently lowers media (`STREAM_MUSIC`) volume ceilings linearly from `100%` down to `40%` as sunset progresses.

### 4. Haptic Layer

- **Resting Rhythm:** Subtle double-pulse rhythm every 12 seconds during late wind-down (`progress ≥ 0.67`), with automatic 45-second idle shutoff when resting untouched.

### 5. Cognitive Layer & Sleep Companion

- **Modular Owl Mascot (`DoomLessOwl`):** A calm, ringless Moon-Hammock Owl (`V4-C`) that shifts expressions with your sunset curve (`awake`, `yawning`, `midBlink`, `sleeping`, `snoozed`, `morning`, `reading`) and honors system `Reduce Motion`.
- **4-7-8 Breathing Orb:** 19-second cadence (`4s` inhale, `7s` hold, `8s` exhale) honoring system `Reduce Motion`.
- **Multi-Layer Soundscapes:** Mix bundled offline Vorbis loops (*Soft Rain*, *Night Breeze*, *Warm Hearth*) with volume control and fade-out sleep timer.
- **Bedside Clock Mode:** OLED burn-in drift clock with `FLAG_KEEP_SCREEN_ON` while active and a subtle charging prompt above 50% intensity.

### 6. Rhythm, Scheduling & Portability

- **Battery-Efficient Scheduling:** Android `AlarmManager` (`setAndAllowWhileIdle`) with reboot/clock-change rescheduling, weekend bedtime rollover accuracy, screen-off loop pausing, live countdown to sunset start, **Snooze 15m / 30m**, **Pause Tonight**, gradual morning dawn auto-clear, and automatic night logging into Drift SQLite.
- **Notifications (max 2):** Optional 30-minute advance sunset notice and optional Morning Check-In (default `8:30 AM`, opens reflection even from warm background state).
- **Quick Settings Tile & Home Widget:** Toggle, resume from snooze, or view countdown from anywhere.
- **Calm Rhythm Hub:** Past 7 days chart, **30-Day Calm Rhythm** grid, **Evening Habits** breakdown, gentle correlations (including balanced disrupting tags), swipe-to-delete with Undo, and quick **Reflect on last night**.
- **Portable Backups:** Export **and import** your sleep journal as JSON via Android Storage Access Framework, with full **Clear All Local Data** reset.
- **OEM Reliability Guidance:** Tailored background-battery keep-alive steps for vivo/OriginOS, Xiaomi/HyperOS, Oppo/ColorOS, OnePlus/OxygenOS, and Samsung/One UI.

---

## Tech Stack

- **Framework:** Flutter (Dart 3.12+)
- **Platform Focus:** Android 10+ (API 29+)
- **State Management:** Riverpod (`riverpod_generator`, `@riverpod`)
- **Storage:** Drift (SQLite), `SharedPreferences`
- **Audio & Typography:** `audioplayers` with bundled `.ogg` loops; bundled offline `Fraunces` & `DM Sans` fonts
- **Vector Artwork & Icons:** Bespoke SVGs (`flutter_svg`) in `assets/svg/` and ringless adaptive/monochrome Android launcher icons
- **Logging:** `logger`

---

## Development & Verification

```bash
dart run build_runner build --delete-conflicting-outputs
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
flutter build apk --debug
```

See [Play Store Launch Checklist](docs/playstore_launch_checklist.md) and [Privacy Policy](docs/privacy_policy.md).

---

## Ethical Commitment

1. **No ads. Ever.**
2. **No dark patterns or streak pressure.**
3. **100% on-device privacy** — zero accounts, analytics, or cloud tracking, and the Accessibility Service never retrieves window content or keystrokes.
4. **User autonomy first** — snooze or pause tonight without losing your nightly schedule.
