import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:doomless/core/constants/sunset_math.dart';
import 'package:doomless/features/settings/data/preferences_repository.dart';
import 'package:doomless/platform/android/accessibility_channel.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('PreferencesRepository', () {
    test('Defaults to 45 minutes and clamps to [15, 120]', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final repo = PreferencesRepository(prefs);

      expect(
        repo.sunsetDurationMinutes,
        equals(SunsetMath.defaultDurationMinutes),
      );
      expect(repo.sunsetDurationMinutes, equals(45));

      await repo.setSunsetDurationMinutes(5);
      expect(repo.sunsetDurationMinutes, equals(15));

      await repo.setSunsetDurationMinutes(240);
      expect(repo.sunsetDurationMinutes, equals(120));
    });

    test(
      'Supports non-destructive skipUntil and clears on setBedtime',
      () async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final repo = PreferencesRepository(prefs);

        await repo.setBedtime(23, 0);
        final future = DateTime.now().add(const Duration(hours: 2));
        await repo.skipUntil(future);
        expect(repo.isSkippedNow(), isTrue);

        await repo.setBedtime(23, 30);
        expect(repo.isSkippedNow(), isFalse);
        expect(repo.getBedtime()?.minute, equals(30));
      },
    );

    test('clearAll wipes stored keys completely', () async {
      SharedPreferences.setMockInitialValues({
        'onboardingComplete': true,
        'bedtimeHour': 23,
        'bedtimeMinute': 15,
        'sunsetDurationMinutes': 60,
        'lastLoggedWindowKey': '2026-12-21',
      });
      final prefs = await SharedPreferences.getInstance();
      final repo = PreferencesRepository(prefs);

      await repo.clearAll();
      expect(repo.isOnboardingComplete, isFalse);
      expect(repo.getBedtime(), isNull);
      expect(repo.sunsetDurationMinutes, equals(45));
      expect(repo.lastLoggedWindowKey, isNull);
    });
  });

  group('AccessibilityChannel', () {
    setUp(() {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
    });

    tearDown(() {
      debugDefaultTargetPlatformOverride = null;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            const MethodChannel('com.doomless.app/sunset_engine'),
            null,
          );
    });

    test(
      'syncToggles writes unprefixed module keys (no double flutter.)',
      () async {
        SharedPreferences.setMockInitialValues({});
        await AccessibilityChannel.syncToggles(
          visual: false,
          interaction: true,
          audio: false,
          haptic: true,
          cognitive: false,
        );
        final prefs = await SharedPreferences.getInstance();
        expect(prefs.getBool('moduleVisual'), isFalse);
        expect(prefs.getBool('moduleInteraction'), isTrue);
        expect(prefs.getBool('moduleAudio'), isFalse);
        expect(prefs.getBool('moduleHaptic'), isTrue);
        expect(prefs.getBool('moduleCognitive'), isFalse);
        expect(prefs.containsKey('flutter.moduleVisual'), isFalse);
      },
    );

    test('setSunsetIntensity persists intensity even when IPC fails', () async {
      SharedPreferences.setMockInitialValues({});
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            const MethodChannel('com.doomless.app/sunset_engine'),
            (_) async {
              throw PlatformException(code: 'UNAVAILABLE');
            },
          );

      final result = await AccessibilityChannel.setSunsetIntensity(
        0.72,
        force: true,
      );
      expect(result, isFalse);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('sunset_intensity'), equals('0.72'));
    });
  });
}
