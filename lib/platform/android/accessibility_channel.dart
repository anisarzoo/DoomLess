import 'dart:developer';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AccessibilityChannel {
  /// Sets the intensity of the sunset interventions (0.0 to 1.0).
  /// This bridges to the native Android AccessibilityService to apply
  /// screen dimming and scroll friction on a system level.
  static Future<bool> setSunsetIntensity(double intensity) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      // Save as string to avoid Android Double/Float type casting ambiguity
      await prefs.setString('sunset_intensity', intensity.toString());
      return true;
    } catch (e) {
      log("Failed to set sunset intensity: $e");
      return false;
    }
  }

  /// Checks if the Accessibility Service is enabled in Android settings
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
}
