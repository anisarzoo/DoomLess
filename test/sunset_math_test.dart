import 'package:flutter_test/flutter_test.dart';
import 'package:doomless/core/constants/sunset_math.dart';

void main() {
  group('SunsetMath - Sigmoid Progress Calculations', () {
    const int duration = 90;

    test('Returns 0.0 when elapsed time is zero or negative', () {
      expect(SunsetMath.calculateSigmoidProgress(0.0, duration), equals(0.0));
      expect(SunsetMath.calculateSigmoidProgress(-10.0, duration), equals(0.0));
    });

    test('Returns 1.0 when elapsed time reaches or exceeds total duration', () {
      expect(SunsetMath.calculateSigmoidProgress(90.0, duration), equals(1.0));
      expect(SunsetMath.calculateSigmoidProgress(120.0, duration), equals(1.0));
    });

    test('Returns approximately 0.5 at the midpoint of the sunset duration', () {
      final midpoint = duration / 2;
      final progress = SunsetMath.calculateSigmoidProgress(midpoint, duration);
      expect(progress, closeTo(0.5, 0.02));
    });

    test('Produces monotonically increasing values throughout duration', () {
      double previous = 0.0;
      for (double t = 0; t <= duration; t += 5.0) {
        final current = SunsetMath.calculateSigmoidProgress(t, duration);
        expect(current, greaterThanOrEqualTo(previous));
        previous = current;
      }
    });
  });

  group('SunsetMath - Bedtime Calculations', () {
    test('Returns 0.0 when far before the sunset window', () {
      // Bedtime at 23:00 (1380 mins), Now at 20:00 (1200 mins), 90 min window
      final progress = SunsetMath.calculateProgressFromBedtime(
        nowMinutes: 1200,
        targetMinutes: 1380,
        sunsetDurationMinutes: 90,
      );
      expect(progress, equals(0.0));
    });

    test('Returns 1.0 at bedtime and within post-bedtime buffer', () {
      // Bedtime at 23:00 (1380 mins), Now at 23:00 (1380 mins)
      final progress = SunsetMath.calculateProgressFromBedtime(
        nowMinutes: 1380,
        targetMinutes: 1380,
        sunsetDurationMinutes: 90,
      );
      expect(progress, equals(1.0));

      // 30 mins after bedtime
      final postBedtimeProgress = SunsetMath.calculateProgressFromBedtime(
        nowMinutes: 1410,
        targetMinutes: 1380,
        sunsetDurationMinutes: 90,
      );
      expect(postBedtimeProgress, equals(1.0));
    });

    test('Handles midnight crossing seamlessly', () {
      // Target bedtime is 00:30 (30 mins), Current time is 23:30 (1410 mins), 90 min window
      final progress = SunsetMath.calculateProgressFromBedtime(
        nowMinutes: 1410,
        targetMinutes: 30,
        sunsetDurationMinutes: 90,
      );
      // Diff is 60 minutes before bedtime in a 90 min window -> elapsed is 30 mins
      expect(progress, greaterThan(0.0));
      expect(progress, lessThan(1.0));
    });
  });

  group('SunsetMath - Multi-Sensory Parameter Curves', () {
    test('Visual curves stay within AGENTS.md parameter ranges', () {
      // At progress 0.0
      expect(SunsetMath.visualSaturation(0.0), equals(1.0));
      expect(SunsetMath.visualWarmthKelvin(0.0), equals(6500.0));
      expect(SunsetMath.visualBrightness(0.0), equals(1.0));
      expect(SunsetMath.visualContrast(0.0), equals(1.0));

      // At progress 1.0
      expect(SunsetMath.visualSaturation(1.0), equals(0.0));
      expect(SunsetMath.visualWarmthKelvin(1.0), equals(1800.0));
      expect(SunsetMath.visualBrightness(1.0), closeTo(0.15, 0.001));
      expect(SunsetMath.visualContrast(1.0), closeTo(0.70, 0.001));
    });

    test('Interaction curves decay logarithmically and scale durations', () {
      // At progress 0.0
      expect(SunsetMath.interactionScrollSpeed(0.0), equals(1.0));
      expect(SunsetMath.interactionTouchDelayMs(0.0), equals(0));
      expect(SunsetMath.interactionContentGap(0.0), equals(1.0));
      expect(SunsetMath.interactionAnimationDuration(0.0), equals(1.0));

      // At progress 1.0
      expect(SunsetMath.interactionScrollSpeed(1.0), closeTo(0.3, 0.01));
      expect(SunsetMath.interactionTouchDelayMs(1.0), equals(200));
      expect(SunsetMath.interactionContentGap(1.0), equals(3.0));
      expect(SunsetMath.interactionAnimationDuration(1.0), equals(2.5));
    });

    test('Audio and Haptic curves respect thresholds', () {
      // Audio
      expect(SunsetMath.audioLowpassCutoffHz(0.0), equals(20000.0));
      expect(SunsetMath.audioLowpassCutoffHz(1.0), equals(2000.0));
      expect(SunsetMath.audioVolumeCeiling(0.0), equals(1.0));
      expect(SunsetMath.audioVolumeCeiling(1.0), closeTo(0.40, 0.001));

      // Haptics (heartbeat activates only in final 33%)
      expect(SunsetMath.hapticHeartbeatBpm(0.0), equals(0.0));
      expect(SunsetMath.hapticHeartbeatBpm(0.5), equals(0.0));
      expect(SunsetMath.hapticHeartbeatBpm(0.67), closeTo(0.0, 0.1));
      expect(SunsetMath.hapticHeartbeatBpm(1.0), closeTo(60.0, 0.001));
    });
  });
}

