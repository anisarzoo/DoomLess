import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:doomless/core/logging/app_logger.dart';

/// Metadata for an installed launchable Android app (used for exemptions).
class InstalledAppInfo {
  const InstalledAppInfo({required this.packageName, required this.label});

  final String packageName;
  final String label;
}

/// Platform channel bridge to the Android Accessibility Service, Scheduler,
/// Widget, Battery Optimization checks, App Picker, and native Share sheet.
class AccessibilityChannel {
  const AccessibilityChannel._();

  static const MethodChannel _engineChannel = MethodChannel(
    'com.doomless.app/sunset_engine',
  );
  static const MethodChannel _accessibilityChannel = MethodChannel(
    'com.doomless.app/accessibility',
  );

  static double? _lastSentIntensity;
  static bool? _lastSentPreview;

  static bool get _isAndroid => defaultTargetPlatform == TargetPlatform.android;

  /// Sends normalized sunset intensity (`0.0`–`1.0`) to Android.
  static Future<bool> setSunsetIntensity(
    double intensity, {
    bool force = false,
    bool isPreview = false,
  }) async {
    final clampedIntensity = intensity.clamp(0.0, 1.0);

    if (!force &&
        _lastSentIntensity != null &&
        _lastSentPreview == isPreview &&
        (clampedIntensity - _lastSentIntensity!).abs() < 0.005) {
      return true;
    }
    _lastSentIntensity = clampedIntensity;
    _lastSentPreview = isPreview;

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('sunset_intensity', clampedIntensity.toString());
    } catch (e) {
      appLogger.w('Failed to persist sunset_intensity: $e');
    }

    if (!_isAndroid) return false;

    try {
      await _engineChannel.invokeMethod('setSunsetIntensity', {
        'intensity': clampedIntensity,
        'isPreview': isPreview,
      });
      return true;
    } on PlatformException catch (e) {
      appLogger.d('Sunset overlay IPC unavailable: ${e.code}');
      return false;
    } on MissingPluginException {
      return false;
    } catch (e) {
      appLogger.w('Failed to set sunset intensity: $e');
      return false;
    }
  }

  /// Reschedules `AlarmManager` wakeups, Quick Settings tile, and Widget state.
  static Future<void> syncSchedule() async {
    if (!_isAndroid) return;
    try {
      await _engineChannel.invokeMethod('syncSchedule');
    } on MissingPluginException {
      // Expected in widget tests or non-Android hosts.
    } catch (e) {
      appLogger.w('Failed to sync sunset schedule: $e');
    }
  }

  /// Cancels all scheduled native sunset/reminder alarms and clears the overlay.
  static Future<void> cancelAlarms() async {
    if (!_isAndroid) return;
    try {
      await _engineChannel.invokeMethod('cancelAlarms');
    } on MissingPluginException {
      // Expected in widget tests or non-Android hosts.
    } catch (e) {
      appLogger.w('Failed to cancel alarms: $e');
    }
  }

  /// Checks whether the DoomLess Accessibility Service is enabled.
  static Future<bool> isAccessibilityEnabled() async {
    if (!_isAndroid) return false;
    try {
      final result = await _accessibilityChannel.invokeMethod<bool>(
        'isAccessibilityEnabled',
      );
      return result ?? false;
    } on MissingPluginException {
      return false;
    } catch (e) {
      appLogger.w('Failed to check accessibility status: $e');
      return false;
    }
  }

  /// Returns whether Android battery optimization is disabled for DoomLess.
  static Future<bool> isIgnoringBatteryOptimizations() async {
    if (!_isAndroid) return true;
    try {
      final result = await _engineChannel.invokeMethod<bool>(
        'isIgnoringBatteryOptimizations',
      );
      return result ?? true;
    } on MissingPluginException {
      return true;
    } catch (e) {
      appLogger.w('Failed to check battery optimization status: $e');
      return true;
    }
  }

  /// Opens Android's battery optimization settings (Play-Store-safe intent).
  static Future<void> openBatterySettings() async {
    if (!_isAndroid) return;
    try {
      await _engineChannel.invokeMethod('openBatterySettings');
    } on MissingPluginException {
      // Expected in tests.
    } catch (e) {
      appLogger.w('Failed to open battery settings: $e');
    }
  }

  /// Returns launchable installed apps sorted alphabetically for app exemptions.
  static Future<List<InstalledAppInfo>> getLaunchableApps() async {
    if (!_isAndroid) return const [];
    try {
      final raw = await _engineChannel.invokeListMethod<dynamic>(
        'getLaunchableApps',
      );
      if (raw == null) return const [];
      return raw
          .whereType<Map<dynamic, dynamic>>()
          .map(
            (m) => InstalledAppInfo(
              packageName: (m['packageName'] ?? '').toString(),
              label: (m['label'] ?? '').toString(),
            ),
          )
          .where((a) => a.packageName.isNotEmpty)
          .toList();
    } on MissingPluginException {
      return const [];
    } catch (e) {
      appLogger.w('Failed to list launchable apps: $e');
      return const [];
    }
  }

  /// Opens Android's native share sheet to export text/JSON journal backups.
  static Future<void> shareText({
    required String text,
    required String subject,
  }) async {
    if (!_isAndroid) return;
    try {
      await _engineChannel.invokeMethod('shareText', {
        'text': text,
        'subject': subject,
      });
    } on MissingPluginException {
      // Expected in tests.
    } catch (e) {
      appLogger.w('Failed to share text: $e');
    }
  }

  /// Requests Android 13+ runtime `POST_NOTIFICATIONS` permission.
  static Future<bool> requestNotificationPermission() async {
    if (!_isAndroid) return false;
    try {
      final result = await _engineChannel.invokeMethod<bool>(
        'requestNotificationPermission',
      );
      return result ?? false;
    } on MissingPluginException {
      return false;
    } catch (e) {
      appLogger.w('Failed to request notification permission: $e');
      return false;
    }
  }

  /// Returns whether notifications are currently permitted on Android.
  static Future<bool> isNotificationPermissionGranted() async {
    if (!_isAndroid) return false;
    try {
      final result = await _engineChannel.invokeMethod<bool>(
        'isNotificationPermissionGranted',
      );
      return result ?? false;
    } on MissingPluginException {
      return false;
    } catch (e) {
      appLogger.w('Failed to check notification permission: $e');
      return false;
    }
  }

  /// Persists module enablement flags using unprefixed Flutter keys.
  static Future<void> syncToggles({
    required bool visual,
    required bool interaction,
    required bool audio,
    required bool haptic,
    required bool cognitive,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('moduleVisual', visual);
      await prefs.setBool('moduleInteraction', interaction);
      await prefs.setBool('moduleAudio', audio);
      await prefs.setBool('moduleHaptic', haptic);
      await prefs.setBool('moduleCognitive', cognitive);
    } catch (e) {
      appLogger.w('Failed to sync module toggles: $e');
    }
  }

  /// Opens the system Accessibility Settings screen.
  static Future<void> openAccessibilitySettings() async {
    if (!_isAndroid) return;
    try {
      await _accessibilityChannel.invokeMethod('openAccessibilitySettings');
    } on MissingPluginException {
      // Expected in widget tests or non-Android hosts.
    } catch (e) {
      appLogger.w('Failed to open accessibility settings: $e');
    }
  }
}
