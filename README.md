# DoomLess — Digital Sleep-Readiness Companion

> **Gradually, scientifically makes your phone boring and unstimulating before bedtime — without hard lockouts or time restrictions.**

---

## 🌅 Core Philosophy

Most screen-time limiters rely on aggressive lockouts, artificial friction, and shame-inducing notifications. When users encounter hard barriers, they either enter a lockout PIN or disable the app entirely.

**DoomLess operates on a different neurobiological principle:**
Rather than kicking the user off their phone, the multi-sensory **Sunset Engine** gradually alters the sensory feedback of the device over a 90-minute sigmoid curve leading up to bedtime. Screen saturation melts away, color temperature warms to candlelight, scrolling develops organic viscosity, high audio frequencies muffle, and gentle heartbeat pulses ground the nervous system. Scrolling becomes naturally unrewarding, allowing the user's brain to choose sleep on its own terms.

---

## ✨ Features & Sensory Layers

### 1. Visual Layer
- **Saturation:** Desaturates display from 100% full color to 0% monochrome.
- **Warmth:** Gradually shifts screen color temperature from 6500K daylight down to 1800K candlelight.
- **Brightness & Contrast:** Gently dims brightness down to 15% and softens harsh contrast.

### 2. Interaction Layer
- **Viscous Scrolling:** Progressively increases scroll drag resistance and adds micro-delays to fast flings.
- **Time Dilation:** Slows down UI animation speeds by up to 2.5x to reduce visual dopamine stimulation.

### 3. Audio Layer
- **Low-pass Filter:** Attenuates harsh, high-frequency transients ($20\text{ kHz} \to 2\text{ kHz}$).
- **Volume Ceiling:** Gently restricts maximum speaker volume down to 40%.

### 4. Haptic Layer
- **Resting Heartbeat:** Subtly pulses a calming 60 BPM tactile rhythm during the final 30 minutes.

### 5. Circadian Dashboard & Journal
- **Circadian Twilight Arc:** Vector clock showing bedtime countdown and current wind-down phase.
- **30-Second Sunset Demo:** Instant on-demand simulation of the full multi-sensory wind-down sequence.
- **Sleep Companion:** Bedside breathing aurora orb (4-7-8 breathing), ambient soundscapes (Pink Noise, Rain, Drone), and tap-to-dim blackout clock mode.
- **Rhythm & Journal (`RhythmView`):** 7-day consistency sparklines, circadian science accordions, and reflection history.
- **Offline Drift SQLite:** Local storage for sleep logs, 5-star ratings, and habit tags (`Reading`, `Calm Mind`, etc.) with zero tracking or ads.

---

## 🏛️ Architecture & Clean Code

- **Framework:** Flutter (Dart 3+)
- **State Management:** Riverpod (`riverpod_generator`, `@riverpod`)
- **Persistence:** Drift (SQLite with schema migrations), `SharedPreferences`
- **Design System:**
  - Charcoal Background (`#0F0F14`), Surface Cards (`#1A1A2E`, `#141422`), Warm Amber (`#F5A623`), Soft Coral (`#E8836B`), Ivory (`#FAF3E8`).
  - Typography: **Fraunces** (headings) & **DM Sans** (body/UI).
  - Outlined rounded icons and 16–24dp soft container geometry.
- **Platforms:** Android 10+ (Accessibility Service & Overlay) and iOS 15+.

---

## 🧪 Testing & Verification

Run automated unit and widget tests:
```bash
flutter test
```

Run static analysis:
```bash
flutter analyze
```

Regenerate Riverpod and Drift code:
```bash
dart run build_runner build --delete-conflicting-outputs
```

---

## 📜 Ethical Commitment

1. **No ads. Ever.** An app dedicated to lowering dopamine exploitation will never serve ads.
2. **No dark patterns.** No streak loss aversion, guilt trips, or artificial urgency.
3. **100% on-device privacy.** All sleep logs, notes, and preferences remain local.
4. **User autonomy first.** Every intervention is adjustable and skippable.
