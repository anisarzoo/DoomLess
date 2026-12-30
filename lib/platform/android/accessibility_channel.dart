import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:doomless/core/logging/app_logger.dart';

/// Metadata for an installed launchable Android app.
class InstalledAppInfo {
  const InstalledAppInfo({required this.packageName, required this.label});

  final String packageName;
  final String label;
}

/// Manufacturer-specific guidance for keeping the Accessibility Service alive.
class OemKeepAliveGuide {
  const OemKeepAliveGuide({
    required this.manufacturer,
    required this.title,
    required this.steps,
  });

  final String manufacturer;
  final String title;
  final String steps;
}

/// Platform channel bridge to Android Accessibility Service, AlarmManager,
/// Widget, Tile, OEM guidance, charging state, App Picker, and SAF import/export.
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

  static Future<void> cancelAlarms() async {
    if (!_isAndroid) return;
    try {
      await _engineChannel.invokeMethod('cancelAlarms');
    } on MissingPluginException {
      // Expected in tests.
    } catch (e) {
      appLogger.w('Failed to cancel alarms: $e');
    }
  }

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

  static Future<bool> isDeviceCharging() async {
    if (!_isAndroid) return false;
    try {
      final result = await _engineChannel.invokeMethod<bool>(
        'isDeviceCharging',
      );
      return result ?? false;
    } on MissingPluginException {
      return false;
    } catch (e) {
      appLogger.d('Failed to check charging status: $e');
      return false;
    }
  }

  static Future<OemKeepAliveGuide?> getOemKeepAliveGuide() async {
    if (!_isAndroid) return null;
    try {
      final map = await _engineChannel.invokeMapMethod<String, dynamic>(
        'getOemKeepAliveGuide',
      );
      if (map == null) return null;
      return OemKeepAliveGuide(
        manufacturer: (map['manufacturer'] ?? '').toString(),
        title: (map['title'] ?? '').toString(),
        steps: (map['steps'] ?? '').toString(),
      );
    } on MissingPluginException {
      return null;
    } catch (e) {
      appLogger.d('Failed to load OEM guide: $e');
      return null;
    }
  }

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

  /// Opens Android's Storage Access Framework picker for importing a JSON backup.
  static Future<String?> pickJsonFile() async {
    if (!_isAndroid) return null;
    try {
      return await _engineChannel.invokeMethod<String>('pickJsonFile');
    } on MissingPluginException {
      return null;
    } catch (e) {
      appLogger.w('Failed to pick JSON file: $e');
      return null;
    }
  }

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

  /// Toggles Android `FLAG_KEEP_SCREEN_ON` for Bedside Clock Mode.
  static Future<void> setKeepScreenOn(bool enabled) async {
    if (!_isAndroid) return;
    try {
      await _engineChannel.invokeMethod('setKeepScreenOn', {
        'enabled': enabled,
      });
    } on MissingPluginException {
      // Expected in tests or non-Android hosts.
    } catch (e) {
      appLogger.d('Failed to toggle keep-screen-on: $e');
    }
  }

  /// Returns and clears a route extra supplied by a notification launch intent.
  static Future<String?> consumeInitialRoute() async {
    if (!_isAndroid) return null;
    try {
      return await _engineChannel.invokeMethod<String>('consumeInitialRoute');
    } on MissingPluginException {
      return null;
    } catch (e) {
      appLogger.d('Failed to read initial route: $e');
      return null;
    }
  }

  /// Listens for warm-start route requests when a notification is tapped while
  /// the app is already alive in memory.
  static void setRouteListener(void Function(String route)? onRoute) {
    if (onRoute == null) {
      _engineChannel.setMethodCallHandler(null);
      return;
    }
    _engineChannel.setMethodCallHandler((call) async {
      if (call.method == 'openRoute' && call.arguments is String) {
        onRoute(call.arguments as String);
      }
    });
  }
}
