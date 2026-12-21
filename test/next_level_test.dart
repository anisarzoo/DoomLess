import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:doomless/core/constants/sunset_math.dart';
import 'package:doomless/core/database/doomless_database.dart';
import 'package:doomless/features/home/domain/sleep_insights.dart';
import 'package:doomless/features/settings/data/preferences_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('SunsetCurvePreset', () {
    test('Early Soften progresses faster than Gentle Drift at midpoint', () {
      final early = SunsetMath.calculateSigmoidProgress(
        22.5,
        45,
        preset: SunsetCurvePreset.earlySoften,
      );
      final balanced = SunsetMath.calculateSigmoidProgress(
        22.5,
        45,
        preset: SunsetCurvePreset.balanced,
      );
      final gentle = SunsetMath.calculateSigmoidProgress(
        22.5,
        45,
        preset: SunsetCurvePreset.gentle,
      );
      expect(early, greaterThan(balanced));
      expect(balanced, greaterThan(gentle));
    });

    test('fromId falls back to balanced for unknown values', () {
      expect(
        SunsetCurvePreset.fromId('unknown'),
        equals(SunsetCurvePreset.balanced),
      );
      expect(
        SunsetCurvePreset.fromId('gentle'),
        equals(SunsetCurvePreset.gentle),
      );
    });
  });

  group('Weekend schedule & new preferences', () {
    test('Uses weekend bedtime on Friday/Saturday when enabled', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final repo = PreferencesRepository(prefs);

      await repo.setBedtime(22, 30);
      await repo.setWeekendScheduleEnabled(true);
      await repo.setWeekendBedtime(0, 15);

      // Monday 2026-12-21
      final weekday = DateTime(2026, 12, 21, 18, 0);
      expect(repo.getEffectiveBedtime(weekday)?.hour, equals(22));
      expect(repo.getEffectiveBedtime(weekday)?.minute, equals(30));

      // Friday 2026-12-25
      final friday = DateTime(2026, 12, 25, 18, 0);
      expect(repo.getEffectiveBedtime(friday)?.hour, equals(0));
      expect(repo.getEffectiveBedtime(friday)?.minute, equals(15));
    });

    test(
      'Stores exempt packages CSV, large text, and breathing haptics',
      () async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final repo = PreferencesRepository(prefs);

        await repo.setExemptPackages({'com.android.camera', 'com.google.maps'});
        expect(
          repo.exemptPackages,
          equals({'com.android.camera', 'com.google.maps'}),
        );

        await repo.setLargeTextEnabled(true);
        expect(repo.isLargeTextEnabled, isTrue);

        await repo.setBreathingHapticsEnabled(false);
        expect(repo.isBreathingHapticsEnabled, isFalse);
      },
    );
  });

  group('computeTopSleepInsight', () {
    SleepLog log(int id, int? rating, String? factors) => SleepLog(
      id: id,
      date: DateTime(2026, 12, id),
      windDownDurationMinutes: 45,
      success: true,
      rating: rating,
      factors: factors,
    );

    test('Returns null when fewer than 3 rated logs exist', () {
      expect(
        computeTopSleepInsight([
          log(1, 5, 'Read a book'),
          log(2, 4, 'Read a book'),
        ]),
        isNull,
      );
    });

    test('Highlights highest-lifting factor with supportive copy', () {
      final insight = computeTopSleepInsight([
        log(1, 5, 'Read a book, Felt calm'),
        log(2, 5, 'Read a book'),
        log(3, 2, 'Felt calm'),
        log(4, 2, null),
      ]);
      expect(insight, isNotNull);
      expect(insight!.factor, equals('Read a book'));
      expect(insight.averageWithFactor, equals(5.0));
      expect(insight.sampleCount, equals(2));
      expect(insight.summary, contains('Read a book'));
    });
  });
}
