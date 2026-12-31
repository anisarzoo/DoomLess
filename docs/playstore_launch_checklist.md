# DoomLess Play Store Launch Checklist

A practical checklist for shipping DoomLess `1.3.0+4` cleanly to Google Play while preserving 100% policy compliance and on-device privacy.

## 1. Release Signing & App Bundle
- [ ] Generate a release upload keystore (keep outside git):
  ```bash
  keytool -genkey -v -keystore ~/doomless-upload.jks -keyalg RSA -keysize 2048 -validity 10000 -alias doomless
  ```
- [ ] Copy `android/key.properties.example` to `android/key.properties` and fill in your keystore path, alias, and passwords.
- [ ] Build & verify the shrunk release bundle:
  ```bash
  flutter build appbundle --release
  ```
- [ ] Test installing the signed release APK/AAB via `bundletool` on a physical device to confirm R8/ProGuard keeps all MethodChannel names (`com.doomless.app/sunset_engine`, `com.doomless.app/accessibility`).

## 2. Accessibility Service Declaration (Required by Google Play)
- [ ] Confirm `android/app/src/main/res/xml/accessibility_service_config.xml` keeps:
  - No `canRetrieveWindowContent="true"`
  - No `flagRequestFilterKeyEvents`
  - Only `typeWindowStateChanged|typeViewScrolled`
- [ ] Record a short (30–60s) unlisted YouTube demo video showing:
  1. Opening DoomLess onboarding and reading the prominent Accessibility disclosure (*"Your data stays on your device — DoomLess never reads screen content, keystrokes, or personal data."*).
  2. Tapping **Enable Permission** and toggling DoomLess on in Android Accessibility Settings.
  3. Returning to DoomLess and using **30s Demo** / **Start Sunset** to visibly warm and dim the screen over another app, plus **Pause Tonight** / **Snooze 15m** to restore clarity.
- [ ] Submit the Accessibility API declaration form in Play Console pointing to that demo video.

## 3. Store Listing Assets & Legal
- [ ] Privacy policy URL hosted publicly (e.g., GitHub Pages or repo raw link pointing to `docs/privacy_policy.md`).
- [ ] App icon: `512×512` PNG generated from `docs/brand_sources/app_icon_fg.svg` / `docs/brand_sources/app_icon_bg.svg`.
- [ ] Feature graphic (`1024×500`): `docs/playstore_assets/feature_graphic.png` (generated from `docs/brand_sources/feature_graphic.svg`).
- [ ] Phone screenshots (minimum 4): Welcome horizon, Dashboard dial with live countdown, Active sunset + Snooze pills, Settings curve preview + Warmth tones, Rhythm hub with 30-day strip, Sleep Companion bedside clock.
- [ ] Data Safety Form: declare **No data collected**, **No data shared**, **On-device storage only**.

## 4. CI / Automation Reminder
- [ ] Note: GitHub Actions CI run `50818164826` failed to start due to GitHub account billing / spending limit rather than code issues. Re-enable billing under **Settings → Billing & plans** in GitHub to restore automated `verify` runs on push/PR.

## 5. Final QA Pass on Device
- [ ] Verify `Warmth Tone` switches cleanly between Candlelight, Deep Amber, and Ember Red live on overlay.
- [ ] Verify `Max Dim Floor` slider updates overlay darkness smoothly (`20%–85%`).
- [ ] Verify `Exempt Apps` removes dimming on Phone/Camera/Maps, and `Soften Earlier Apps` triggers extra softening + dismissible `"Take a slow breath…"` cue.
- [ ] Verify `Snooze 15m` / `Resume Now` from both the notification and Home Widget / Quick Settings Tile.
- [ ] Verify `Export Sleep Journal (JSON)` → `Clear All Local Data` → `Import Sleep Journal (JSON)` restores nights with zero duplicates.
- [ ] Verify `Morning Check-In` notification fires cleanly at the configured time (`8:30 AM` default).

