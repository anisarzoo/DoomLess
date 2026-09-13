import 'dart:developer';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AccessibilityChannel {
  static double? _lastSentIntensity;

  /// Sets the intensity of the sunset interventions (0.0 to 1.0).
  /// This bridges to the native Android AccessibilityService to apply
  /// screen dimming and scroll friction on a system level.
  static Future<bool> setSunsetIntensity(double intensity, {bool force = false}) async {
    final clampedIntensity = intensity.clamp(0.0, 1.0);
    
    // Avoid redundant IPC and disk writes if intensity hasn't meaningfully changed (< 0.5%)
    if (!force && _lastSentIntensity != null) {
      if ((clampedIntensity - _lastSentIntensity!).abs() < 0.005) {
        return true;
      }
    }
    _lastSentIntensity = clampedIntensity;

    try {
      const platform = MethodChannel('com.doomless.app/sunset_engine');
      await platform.invokeMethod('setSunsetIntensity', {'intensity': clampedIntensity});
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('sunset_intensity', clampedIntensity.toString());
      return true;
    } catch (e) {
      log("Failed to set sunset intensity: $e");
      return false;
    }
  }

  static Future<bool> isAccessibilityEnabled() async {
    try {
      const platform = MethodChannel('com.doomless.app/accessibility');
      final result = await platform.invokeMethod<bool>('isAccessibilityEnabled');
      return result ?? false;
    } catch (e) {
      log("Failed to check accessibility status: $e");
      return false;
    }
  }

  static Future<void> syncToggles({
    required bool visual,
    required bool interaction,
    required bool audio,
    required bool haptic,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('flutter.moduleVisual', visual);
      await prefs.setBool('flutter.moduleInteraction', interaction);
      await prefs.setBool('flutter.moduleAudio', audio);
      await prefs.setBool('flutter.moduleHaptic', haptic);
    } catch (e) {
      log("Failed to sync toggles: $e");
    }
  }

  static Future<void> openAccessibilitySettings() async {
    try {
      const platform = MethodChannel('com.doomless.app/accessibility');
      await platform.invokeMethod('openAccessibilitySettings');
    } catch (e) {
      log("Failed to open accessibility settings: $e");
    }
  }
}

