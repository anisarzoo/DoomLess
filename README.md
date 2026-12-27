<div align="center">

# DoomLess

**Digital Sleep-Readiness Companion**

Flutter & Dart · Riverpod · Drift (SQLite) · Android 10+

> *Gradually softens your phone before bedtime — without hard lockouts or time restrictions.*

</div>

---

## Screenshots

<p align="center">
  <img src="assets/screenshots/tonight-daylight.png" alt="Tonight Dashboard — Daylight" width="24%" />
  <img src="assets/screenshots/sunset-twilight.png" alt="Sunset Engine — 69% Twilight Wind-Down" width="24%" />
  <img src="assets/screenshots/rhythm.png" alt="Sleep Rhythm & Nightly Journal" width="24%" />
  <img src="assets/screenshots/settings.png" alt="Sunset Curve & Preferences" width="24%" />
</p>

<p align="center">
  <sub><strong>Tonight (Daylight)</strong> · <strong>Sunset Engine (69% OS-level amber overlay)</strong> · <strong>Sleep Rhythm</strong> · <strong>Preferences</strong></sub>
</p>

---

## Core Philosophy

Most screen-time limiters rely on abrupt lockouts, artificial friction, and guilt-inducing notifications.

**DoomLess takes a gentler approach:** leading up to your target bedtime, the **Sunset Engine** follows a normalized sigmoid curve (default **45 minutes**, adjustable **15–120 minutes**) to gradually warm and dim your screen, introduce gentle tactile scroll friction, cap loud media volume, and ease into a bedside Sleep Companion. You stay in complete control and can pause tonight or adjust any layer at any time.

---

## Features & Sensory Layers (Android 10+)

### 1. Visual Layer
- **Warmth & Dimming Overlay:** Android `TYPE_ACCESSIBILITY_OVERLAY` smoothly transitions to a warm amber tint and soothing twilight dim (capped to preserve emergency legibility).
- **Independent Control:** Toggle the Visual Layer independently in real time.

### 2. Interaction Layer
- **Scroll Friction & Pacing:** Rate-limited gentle tactile ticks on scrolling above 35% intensity, plus smooth in-app animation pacing (`1.0x → 2.5x`) following the sigmoid curve.

### 3. Audio Layer
- **Volume Ceiling:** Gently lowers media (`STREAM_MUSIC`) volume ceilings linearly from `100%` down to `40%` as sunset progresses.

### 4. Haptic Layer
- **Resting Rhythm:** Subtle double-pulse rhythm every 12 seconds during late wind-down (`progress ≥ 0.67`), with automatic 45-second idle shutoff when the phone rests untouched.

### 5. Cognitive Layer & Sleep Companion
- **Mindful Prompts:** Gentle evening prompts surfaced on the Dashboard as bedtime approaches.
- **4-7-8 Breathing Orb:** Full 19-second breathing cadence (`4s` inhale, `7s` hold, `8s` exhale) honoring system Reduce Motion.
- **Offline Ambient Soundscapes:** Seamless looping bundled Vorbis audio (*Soft Rain*, *Night Breeze*, *Warm Hearth*, *Sound Off*) via `audioplayers`.
- **Bedside Clock Mode:** Tap-to-dim minimal clock with deduplicated sleep logging recording actual elapsed wind-down minutes.

### 6. Scheduling, Reminders & Local Privacy
- **Battery-Efficient Scheduling:** Uses Android `AlarmManager` (`setAndAllowWhileIdle`) with reboot/clock-change rescheduling — zero 24/7 polling foreground service.
- **Advance Notice:** Optional gentle notification 30 minutes before sunset begins (with runtime Android 13+ `POST_NOTIFICATIONS` request).
- **Offline Drift SQLite:** Sleep logs, ratings, and habit tags live strictly on-device, with a full **Clear All Local Data** reset inside Settings.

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

---

## Ethical Commitment

1. **No ads. Ever.**
2. **No dark patterns or streak pressure.**
3. **100% on-device privacy** — zero accounts, analytics, or cloud tracking, and the Accessibility Service never retrieves window content or keystrokes.
4. **User autonomy first** — pause tonight without losing your nightly schedule.
