# DoomLess Privacy Policy

**Last updated:** December 21, 2026

DoomLess is built to help you wind down before sleep **without collecting your personal data**.

## Summary
- **No accounts or sign-ins**
- **No ads, analytics, or tracking SDKs**
- **No cloud servers** — all sleep logs, ratings, habit tags, and preferences stay strictly on your device

## Android Permissions & How They Are Used
1. **Accessibility Service (`BIND_ACCESSIBILITY_SERVICE`)**
   - Used solely to render a warm dimming overlay across apps, lower loud media volume ceilings, add subtle tactile scroll friction cues, and honor your **Exempt Apps** list.
   - DoomLess sets `canRetrieveWindowContent="false"` and does **not** filter keystrokes. It **never** reads, stores, or transmits screen text, typed content, or usage history.
   - Only the foreground app's package name is checked in memory to pause dimming inside apps you explicitly exempt.
2. **Notifications (`POST_NOTIFICATIONS`)**
   - Used solely for optional advance wind-down reminders (30 minutes before sunset) and the ongoing wind-down status notification with its **Pause Tonight** button.
3. **Vibration (`VIBRATE`)**
   - Used solely for subtle scroll friction cues, late wind-down breathing rhythm pulses, and optional 4-7-8 breathing haptics.
4. **Boot Completed (`RECEIVE_BOOT_COMPLETED`)**
   - Used solely to reschedule your nightly `AlarmManager` sunset and reminder wakeups after a device restart.

## Data Control & Deletion
- **Export:** You can export your local sleep journal as JSON at any time from **Preferences → Data & Privacy → Export Sleep Journal (JSON)**.
- **Delete:** Tap **Preferences → Data & Privacy → Clear All Local Data** to permanently remove all logs, preferences, and scheduled alarms from your device. Uninstalling DoomLess also removes all local data.

## Contact
For questions regarding privacy, open an issue in the DoomLess repository.

