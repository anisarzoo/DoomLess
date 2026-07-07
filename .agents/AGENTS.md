# DoomLess — Project Rules

## Project Overview
DoomLess is a digital sleep-readiness app that **gradually, scientifically** makes the phone boring and unstimulating before bedtime — without hard lockouts or time restrictions. It uses a multi-sensory "Sunset Engine" that orchestrates visual, interaction, audio, and haptic interventions on a sigmoid curve leading up to the user's intended bedtime.

**Core Philosophy:** The user should never feel *forced* to stop. The app should make scrolling so organically uninteresting that the brain decides to sleep on its own.

---

## Tech Stack

- **Framework:** Flutter (Dart)
- **State Management:** Riverpod (prefer `riverpod` with code generation)
- **Local Storage:** Hive or SharedPreferences for settings; Drift (SQLite) for sleep logs
- **Platform Channels:** Method channels for Android AccessibilityService / Overlay and iOS ScreenTime API
- **Architecture:** Clean Architecture (Presentation → Domain → Data) with feature-first folder structure
- **Minimum SDK:** Android 10 (API 29), iOS 15

---

## Folder Structure

```
lib/
├── core/                    # Shared utilities, constants, theme, extensions
│   ├── theme/               # AppTheme, ColorTokens, TextStyles
│   ├── constants/           # Durations, curve definitions, defaults
│   └── extensions/          # Dart extensions
├── features/
│   ├── sunset_engine/       # Core engine: timer, sigmoid curves, state machine
│   │   ├── domain/
│   │   ├── data/
│   │   └── presentation/
│   ├── visual_layer/        # Screen overlay: warmth, saturation, brightness, contrast
│   ├── interaction_layer/   # Scroll resistance, touch delay, content spacing
│   ├── audio_layer/         # Low-pass filter, volume ceiling, ambient overlay
│   ├── haptic_layer/        # Heartbeat pulses, breathing haptics
│   ├── cognitive_layer/     # Breathing prompts, awareness nudges, blur gates
│   ├── sleep_companion/     # Post-sunset ambient screen
│   ├── onboarding/          # Welcome flow, permissions, preferences
│   ├── home/                # Dashboard, tonight's status, weekly sparkline
│   ├── settings/            # All user preferences
│   └── morning_reflection/  # Next-day summary and trends
├── platform/                # Platform channel interfaces
│   ├── android/             # AccessibilityService, overlay, audio hooks
│   └── ios/                 # ScreenTime API, notification extensions
└── main.dart
```

---

## Design System Rules

### Colors
- **Background:** `#0F0F14` (deep charcoal) — never pure black `#000000`
- **Surface:** `#1A1A2E` (slightly lighter charcoal for cards/sheets)
- **Primary Accent:** `#F5A623` (warm amber)
- **Secondary Accent:** `#E8836B` (soft coral)
- **Text Primary:** `#FAF3E8` (soft ivory) — never pure white `#FFFFFF`
- **Text Secondary:** `#C8C8D4` (muted lavender-gray)
- **Success:** `#7EC8A0` (muted sage green)
- **Danger/Warning:** `#D4836B` (desaturated terracotta) — never bright red

### Typography
- **Display/Headings:** "Fraunces" (variable, optical size axis) — gives warmth and character
- **Body/UI:** "DM Sans" or "Outfit" — clean, humanist sans-serif
- **Body size:** 16sp minimum; line height 1.5–1.6
- **Never** use system default fonts

### Shape & Motion
- Border radius: 16–24dp on all containers (soft, approachable feel)
- Icon style: Outlined, rounded line icons only — never filled or sharp
- All transitions: Use `Curves.easeInOutCubic` with 300–500ms duration
- No abrupt state changes — everything fades, slides, or morphs
- Respect system `Reduce Motion` accessibility setting

### Spacing
- Use an 8dp grid system
- Generous whitespace — the app should feel airy and calm, not dense

---

## Tone of Voice Rules

### Always
- Be warm, supportive, and curiosity-driven
- Frame everything as empowerment: "You chose to wind down"
- Use gentle metaphors: sunset, drifting, softening
- Celebrate consistency without creating streak pressure

### Never
- Use guilt, shame, or fear: ~~"You wasted 2 hours"~~
- Use urgent or alarming language: ~~"Screen time limit reached!"~~
- Use gamification pressure: ~~"Don't break your streak!"~~
- Send push notifications urging the user to return

### Examples
| ❌ Don't say | ✅ Say instead |
|---|---|
| "You spent too much time scrolling" | "Your wind-down lasted 47 minutes — right in your comfort zone" |
| "Screen time limit reached!" | "Your sunset is almost complete. Ready for rest?" |
| "Warning: bedtime in 10 minutes" | "The night is getting cozy. Your sunset is 80% through." |
| "You failed to sleep on time" | "Last night took a little longer — that's okay, every night is different" |

---

## Sunset Engine Rules

### Curves
- All intervention parameters follow a **sigmoid curve** unless otherwise specified
- Sigmoid formula: `f(t) = 1 / (1 + e^(-k*(t - t0)))` where `k` controls steepness
- Default window: 90 minutes before user's set bedtime
- User-adjustable range: 30–120 minutes

### Parameter Ranges
```
Visual:
  saturation:    100% → 0%      (sigmoid)
  warmth:        6500K → 1800K  (linear)
  brightness:    user → 15%     (sigmoid)
  contrast:      100% → 70%     (linear)

Interaction:
  scroll_speed:  1.0x → 0.3x   (logarithmic)
  touch_delay:   0ms → 200ms   (linear)
  content_gap:   1.0x → 3.0x   (linear)
  anim_duration: 1.0x → 2.5x   (linear)

Audio:
  lowpass_cutoff: 20kHz → 2kHz  (sigmoid)
  volume_cap:     100% → 40%   (linear)

Haptic:
  heartbeat:     off → 60 BPM  (fade in at T-30)
```

### Intervention Modules
- Each module (visual, interaction, audio, haptic, cognitive) is independent and can be toggled
- The Sunset Engine emits a normalized `progress` value (0.0–1.0) and each module applies its own curve
- Modules must gracefully handle being enabled/disabled mid-sunset

---

## Code Style Rules

### Dart
- Use `dart format` with default line length (80)
- Prefer `final` and `const` wherever possible
- Use `sealed class` for state modeling (Dart 3+)
- All public APIs must have dartdoc comments
- No `print()` in production code — use a proper logger (e.g., `logger` package)
- Platform channel calls must be wrapped in try/catch with graceful fallbacks

### Naming
- Feature folders: `snake_case`
- Classes: `PascalCase`
- Files: `snake_case.dart`
- Constants: `camelCase` (Dart convention)
- Widget keys: descriptive, prefixed with feature name (e.g., `sunsetProgressArc`)

### Testing
- Unit tests for Sunset Engine curve calculations
- Widget tests for all screens
- Integration tests for the full sunset flow
- Golden tests for design system compliance

---

## Platform-Specific Rules

### Android
- AccessibilityService must request **only** the event types it needs (avoid `typeAllMask`)
- Overlay window type: `TYPE_ACCESSIBILITY_OVERLAY` (preferred) or `SYSTEM_ALERT_WINDOW`
- Foreground service notification must be discreet and on-brand (warm amber icon, minimal text)
- Target SDK: latest stable; min SDK: 29
- ProGuard/R8 rules must preserve platform channel method names

### iOS
- Use ScreenTime API for usage monitoring where available
- Live Activities for ambient sunset progress indicator
- No system-wide overlay possible — focus the full engine on in-app content views
- Request notification permission only for the Sleep Companion feature

---

## Ethical Rules

1. **No ads. Ever.** An app about reducing dopamine exploitation cannot itself exploit dopamine.
2. **No dark patterns.** No forced upsells, no artificial urgency, no fake social proof.
3. **No unnecessary data collection.** Sleep logs stay on-device by default. Cloud sync is opt-in only.
4. **No streak pressure.** Show consistency trends, never "streak" counts with loss aversion.
5. **No push notifications urging return.** The only notifications are: sunset starting (if enabled) and morning reflection (if enabled).
6. **Respect user autonomy.** Every intervention must be skippable. The user is always in control.

---

## Documentation Rules

- Every feature must have a brief `README.md` in its feature folder
- Complex algorithms (sigmoid curves, audio filtering) must include inline references to the scientific source
- CHANGELOG.md must be maintained with every release
- Commit messages follow Conventional Commits: `feat:`, `fix:`, `docs:`, `refactor:`, `test:`
