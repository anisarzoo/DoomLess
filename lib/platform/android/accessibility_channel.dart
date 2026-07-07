import 'dart:developer';
import 'package:flutter/services.dart';

class AccessibilityChannel {
  static const MethodChannel _channel = MethodChannel('com.doomless.app/sunset_engine');

  /// Sets the intensity of the sunset interventions (0.0 to 1.0).
  /// This bridges to the native Android AccessibilityService to apply
  /// screen dimming and scroll friction on a system level.
  static Future<bool> setSunsetIntensity(double intensity) async {
    try {
      final result = await _channel.invokeMethod<bool>('setSunsetIntensity', {
        'intensity': intensity,
      });
      return result ?? false;
    } on PlatformException catch (e) {
      log("Failed to set sunset intensity: '${e.message}'.");
      return false;
    }
  }
}
