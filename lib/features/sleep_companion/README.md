# Sleep Companion Feature

The bedside ambient display designed to ease the transition from screen time into restful sleep.

## Key Capabilities
- **4-7-8 Breathing Orb:** True 19-second breathing cadence (`4s` inhale, `7s` hold, `8s` exhale) honoring system Reduce Motion.
- **Offline Ambient Soundscapes:** Seamless looping bundled Vorbis audio (*Soft Rain*, *Night Breeze*, *Warm Hearth*, *Sound Off*) played via `audioplayers` (`data/ambient_sound_service.dart`).
- **Bedside Clock Mode:** Tap to dim the screen to a minimal twilight clock.
- **Deduplicated Sleep Logging:** Records at most one entry per evening window in Drift using actual elapsed wind-down minutes.
