# Onboarding Feature

Guides new users through initial setup, principles, and Android permissions.

## Screens
1. **`WelcomeScreen`:** Introduces DoomLess's 3 core pillars over full-bleed layered SVG dusk artwork (`assets/svg/welcome_horizon.svg`) with the ringless brand mark (`assets/svg/brand_mark.svg`).
2. **`BedtimePickerScreen`:** Wheel picker reading `prefs.sunsetDurationMinutes` dynamically (default `45` minutes) and scheduling Android `AlarmManager` wakeups.
3. **`PermissionsScreen`:** Requests Android 13+ notification permission and links transparently to Android Accessibility Settings.
