import 'package:flutter_test/flutter_test.dart';
import 'package:doomless/core/constants/sunset_math.dart';
import 'package:doomless/features/sunset_engine/domain/sunset_state.dart';
import 'package:doomless/features/sunset_engine/domain/sunset_intervention_bundle.dart';

void main() {
  group('SunsetMath - Sigmoid Progress Calculations', () {
    const int duration = 45;

    test('Returns 0.0 when elapsed time is zero or negative', () {
      expect(SunsetMath.calculateSigmoidProgress(0.0, duration), equals(0.0));
      expect(SunsetMath.calculateSigmoidProgress(-10.0, duration), equals(0.0));
    });

    test('Returns 1.0 when elapsed reaches duration or duration <= 0', () {
      expect(SunsetMath.calculateSigmoidProgress(45.0, duration), equals(1.0));
      expect(SunsetMath.calculateSigmoidProgress(90.0, duration), equals(1.0));
      expect(SunsetMath.calculateSigmoidProgress(5.0, 0), equals(1.0));
      expect(SunsetMath.calculateSigmoidProgress(5.0, -5), equals(1.0));
    });

    test('Returns approximately 0.5 at midpoint', () {
      final progress = SunsetMath.calculateSigmoidProgress(
        duration / 2,
        duration,
      );
      expect(progress, closeTo(0.5, 0.02));
    });

    test('Produces monotonically increasing values across duration', () {
      double previous = 0.0;
      for (double t = 0; t <= duration; t += 2.5) {
        final current = SunsetMath.calculateSigmoidProgress(t, duration);
        expect(current, greaterThanOrEqualTo(previous));
        previous = current;
      }
    });
  });

  group('SunsetMath - Bedtime Calculations', () {
    test('Returns 0.0 before the window and after post-bedtime hold', () {
      expect(
        SunsetMath.calculateProgressFromBedtime(
          nowMinutes: 1200,
          targetMinutes: 1380,
          sunsetDurationMinutes: 45,
        ),
        equals(0.0),
      );
      // 120 minutes after bedtime exits the hold window
      expect(
        SunsetMath.calculateProgressFromBedtime(
          nowMinutes: 1500,
          targetMinutes: 1380,
          sunsetDurationMinutes: 45,
        ),
        equals(0.0),
      );
    });

    test('Returns 1.0 at bedtime and inside post-bedtime buffer', () {
      expect(
        SunsetMath.calculateProgressFromBedtime(
          nowMinutes: 1380,
          targetMinutes: 1380,
          sunsetDurationMinutes: 45,
        ),
        equals(1.0),
      );
      expect(
        SunsetMath.calculateProgressFromBedtime(
          nowMinutes: 1410,
          targetMinutes: 1380,
          sunsetDurationMinutes: 45,
        ),
        equals(1.0),
      );
    });

    test('Handles midnight crossing in both directions', () {
      // Late evening -> after-midnight bedtime (23:55 -> 00:30, 45m window)
      final lateToEarly = SunsetMath.calculateProgressFromBedtime(
        nowMinutes: 23 * 60 + 55,
        targetMinutes: 30,
        sunsetDurationMinutes: 45,
      );
      expect(lateToEarly, greaterThan(0.0));
      expect(lateToEarly, lessThan(1.0));

      // Early morning -> before-midnight bedtime (00:15 -> 23:45 = 30m past)
      final earlyPastLate = SunsetMath.calculateProgressFromBedtime(
        nowMinutes: 15,
        targetMinutes: 23 * 60 + 45,
        sunsetDurationMinutes: 45,
      );
      expect(earlyPastLate, equals(1.0));
    });

    test('Computes window end across midnight accurately', () {
      final now = DateTime(2026, 12, 21, 23, 30);
      final end = SunsetMath.currentWindowEnd(
        now: now,
        bedtimeHour: 0,
        bedtimeMinute: 15,
      );
      expect(end.difference(now).inMinutes, equals(165));
    });
  });

  group('SunsetMath - Multi-Sensory Curves & Domain Models', () {
    test('Curves clamp inputs outside [0, 1]', () {
      expect(SunsetMath.visualSaturation(-0.5), equals(1.0));
      expect(SunsetMath.visualSaturation(1.5), equals(0.0));
      expect(SunsetMath.visualWarmthKelvin(2.0), equals(1800.0));
      expect(SunsetMath.visualBrightness(2.0), closeTo(0.15, 0.001));
      expect(SunsetMath.visualContrast(2.0), closeTo(0.70, 0.001));
      expect(SunsetMath.interactionScrollSpeed(2.0), closeTo(0.3, 0.01));
      expect(SunsetMath.interactionTouchDelayMs(2.0), equals(200));
      expect(SunsetMath.interactionContentGap(2.0), equals(3.0));
      expect(SunsetMath.interactionAnimationDuration(2.0), equals(2.5));
      expect(SunsetMath.audioLowpassCutoffHz(2.0), equals(2000.0));
      expect(SunsetMath.audioVolumeCeiling(2.0), closeTo(0.40, 0.001));
      expect(SunsetMath.hapticHeartbeatBpm(0.5), equals(0.0));
      expect(SunsetMath.hapticHeartbeatBpm(0.67), closeTo(0.0, 0.01));
      expect(SunsetMath.hapticHeartbeatBpm(1.0), closeTo(60.0, 0.001));
    });

    test('SunsetState.fromProgress collapses boundaries cleanly', () {
      expect(SunsetState.fromProgress(0.0), equals(const SunsetIdle()));
      expect(SunsetState.fromProgress(0.0002), equals(const SunsetIdle()));
      expect(SunsetState.fromProgress(0.5), equals(const SunsetActive(0.5)));
      expect(SunsetState.fromProgress(0.9998), equals(const SunsetComplete()));
      expect(SunsetState.fromProgress(1.0), equals(const SunsetComplete()));
    });

    test('SunsetInterventionBundle preserves disabled flags at progress 0', () {
      final bundle = SunsetInterventionBundle.fromProgress(
        0.0,
        visualEnabled: false,
        interactionEnabled: false,
        audioEnabled: false,
        hapticEnabled: false,
        cognitiveEnabled: false,
      );
      expect(bundle.visual.isEnabled, isFalse);
      expect(bundle.interaction.isEnabled, isFalse);
      expect(bundle.audio.isEnabled, isFalse);
      expect(bundle.haptic.isEnabled, isFalse);
      expect(bundle.cognitive.isEnabled, isFalse);
    });
  });
}
