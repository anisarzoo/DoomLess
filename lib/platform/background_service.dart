import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:doomless/platform/android/accessibility_channel.dart';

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
  Timer.periodic(const Duration(seconds: 30), (timer) async {
    final prefs = await SharedPreferences.getInstance();
    final hour = prefs.getInt('bedtimeHour');
    final minute = prefs.getInt('bedtimeMinute');

    if (hour != null && minute != null) {
      final now = DateTime.now();
      final nowMinutes = now.hour * 60 + now.minute + now.second / 60.0;
      var targetMinutes = hour * 60.0 + minute;

      // Handle crossing midnight
      if (targetMinutes < 12 * 60 && nowMinutes > 12 * 60) {
         targetMinutes += 24 * 60;
      } else if (nowMinutes < 12 * 60 && targetMinutes > 12 * 60) {
         targetMinutes -= 24 * 60;
      }

      final diffMinutes = targetMinutes - nowMinutes;
      const int sunsetDurationMinutes = 90;

      double progress = 0.0;
      if (diffMinutes <= 0 && diffMinutes > -120) {
        progress = 1.0;
      } else if (diffMinutes > sunsetDurationMinutes || diffMinutes <= -120) {
        progress = 0.0;
      } else {
        final k = 0.1;
        final t0 = sunsetDurationMinutes / 2;
        final t = sunsetDurationMinutes - diffMinutes;
        
        progress = 1 / (1 + math.exp(-k * (t - t0)));
        progress = progress.clamp(0.0, 1.0);
      }

      // Update the notification UI only if percentage changed
      final progressInt = (progress * 100).toInt();
      if (service is AndroidServiceInstance && progressInt != lastProgressInt) {
        service.setForegroundNotificationInfo(
          title: "DoomLess Sunset Engine",
          content: "Progress: $progressInt%",
        );
        lastProgressInt = progressInt;
      }

      // Send to Accessibility service
      AccessibilityChannel.setSunsetIntensity(progress);
    } else {
      // Send 0.0 to Accessibility service to clear any stale overlay
      AccessibilityChannel.setSunsetIntensity(0.0);
    }
  });
}
