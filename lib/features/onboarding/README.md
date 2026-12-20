# Onboarding Feature

Guides new users through initial setup, principles, and Android permissions.

## Screens
1. **`WelcomeScreen`:** Introduces DoomLess's 3 core pillars using bundled `Fraunces`/`DM Sans` fonts and compressed WebP artwork (`assets/images/welcome_bg.webp`).
2. **`BedtimePickerScreen`:** Wheel picker reading `prefs.sunsetDurationMinutes` dynamically (default `45` minutes) and scheduling Android `AlarmManager` wakeups.
3. **`PermissionsScreen`:** Requests Android 13+ notification permission and links transparently to Android Accessibility Settings.
