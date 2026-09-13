import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:doomless/platform/android/accessibility_channel.dart';
import 'package:doomless/core/constants/sunset_math.dart';
Future<void> initializeService() async {
  final service = FlutterBackgroundService();

  const AndroidNotificationChannel channel = AndroidNotificationChannel(
    'doomless_foreground',
    'Sunset Engine',
    description: 'Keeps the sunset engine running in the background.',
    importance: Importance.low, // low importance keeps it silent
  );

  final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
      FlutterLocalNotificationsPlugin();

  await flutterLocalNotificationsPlugin.resolvePlatformSpecificImplementation<
      AndroidFlutterLocalNotificationsPlugin>()?.createNotificationChannel(channel);

  await service.configure(
    androidConfiguration: AndroidConfiguration(
      onStart: onStart,
      autoStart: true,
      isForegroundMode: true,
      notificationChannelId: 'doomless_foreground',
      initialNotificationTitle: 'DoomLess',
      initialNotificationContent: 'Guarding your sunset',
      foregroundServiceNotificationId: 888,
    ),
    iosConfiguration: IosConfiguration(
      autoStart: true,
      onForeground: onStart,
      onBackground: onIosBackground,
    ),
  );

  await service.startService();
}

@pragma('vm:entry-point')
Future<bool> onIosBackground(ServiceInstance service) async {
  return true;
}

@pragma('vm:entry-point')
void onStart(ServiceInstance service) async {
  DartPluginRegistrant.ensureInitialized();
  WidgetsFlutterBinding.ensureInitialized();

  if (service is AndroidServiceInstance) {
    service.on('setAsForeground').listen((event) {
      service.setAsForegroundService();
    });

    service.on('setAsBackground').listen((event) {
      service.setAsBackgroundService();
    });
  }

  service.on('stopService').listen((event) {
    service.stopSelf();
  });

  // The background timer
  int? lastProgressInt;
  Timer.periodic(const Duration(seconds: 2), (timer) async {
    final prefs = await SharedPreferences.getInstance();
    final bool isManualActive = prefs.getBool('isManualSunsetActive') ?? false;
    final int? manualStartMs = prefs.getInt('manualSunsetStartTime');
    final int sunsetDurationMinutes = prefs.getInt('sunsetDurationMinutes') ?? 90;

    double progress = 0.0;

    if (isManualActive && manualStartMs != null) {
      final startTime = DateTime.fromMillisecondsSinceEpoch(manualStartMs);
      final elapsedMinutes = DateTime.now().difference(startTime).inSeconds / 60.0;
      progress = SunsetMath.calculateSigmoidProgress(elapsedMinutes, sunsetDurationMinutes);
    } else {
      final bool isAutoEnabled = prefs.getBool('isAutoSunsetEnabled') ?? true;
      final hour = prefs.getInt('bedtimeHour');
      final minute = prefs.getInt('bedtimeMinute');

      if (isAutoEnabled && hour != null && minute != null) {
        final now = DateTime.now();
        final nowMinutes = now.hour * 60 + now.minute + now.second / 60.0;
        var targetMinutes = hour * 60.0 + minute;

        // Handle crossing midnight
        if (targetMinutes < 12 * 60 && nowMinutes > 12 * 60) {
          targetMinutes += 24 * 60;
        } else if (nowMinutes < 12 * 60 && targetMinutes > 12 * 60) {
          targetMinutes -= 24 * 60;
        }

        progress = SunsetMath.calculateProgressFromBedtime(
          nowMinutes: nowMinutes,
          targetMinutes: targetMinutes,
          sunsetDurationMinutes: sunsetDurationMinutes,
        );
      }
    }

    // Update the notification UI only if percentage changed
    final progressInt = (progress * 100).toInt();
    if (service is AndroidServiceInstance && progressInt != lastProgressInt) {
      if (progressInt > 0) {
        service.setForegroundNotificationInfo(
          title: "DoomLess • Wind-Down Active",
          content: "Screen softening gently ($progressInt%)",
        );
      } else {
        service.setForegroundNotificationInfo(
          title: "DoomLess",
          content: "Guarding your sunset",
        );
      }
      lastProgressInt = progressInt;
    }

    // Send to Accessibility service
    AccessibilityChannel.setSunsetIntensity(progress);
  });
}
