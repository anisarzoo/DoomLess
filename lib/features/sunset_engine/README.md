# Sunset Engine

Core orchestrator translating circadian time curves into multi-sensory wind-down interventions.

## Overview
Calculates normalized progression (`0.0 → 1.0`) across an adjustable window (`15–120` minutes, default `45` minutes) before scheduled bedtime, synced natively on Android via `AlarmManager` (`SunsetScheduler.kt`) and `SunsetAccessibilityService.kt`.

## Modes
- **Scheduled Bedtime Sunset:** Starts automatically at `bedtime - duration` when `isAutoSunsetEnabled` is on and tonight is not paused.
- **Manual Sunset:** On-demand wind-down triggered by the user.
- **Pause Tonight (`skipTonight`):** Non-destructively pauses tonight's window without clearing the saved bedtime target.
- **30-Second Preview:** Temporary demo override allowing instant feedback without altering the saved schedule.
