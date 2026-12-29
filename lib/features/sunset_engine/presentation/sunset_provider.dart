import 'dart:async';
import 'package:flutter/scheduler.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:doomless/features/settings/data/preferences_repository.dart';
import 'package:doomless/platform/android/accessibility_channel.dart';
import 'package:doomless/core/constants/sunset_math.dart';
import 'package:doomless/features/sunset_engine/domain/sunset_state.dart';
import 'package:doomless/features/sunset_engine/domain/sunset_intervention_bundle.dart';

part 'sunset_provider.g.dart';

@riverpod
SunsetInterventionBundle sunsetInterventionBundle(Ref ref) {
  final sunsetState = ref.watch(sunsetEngineProvider);
  final prefs = ref.watch(preferencesRepositoryProvider);

  return SunsetInterventionBundle.fromProgress(
    sunsetState.progress,
    visualEnabled: prefs.isVisualModuleEnabled,
    interactionEnabled: prefs.isInteractionModuleEnabled,
    audioEnabled: prefs.isAudioModuleEnabled,
    hapticEnabled: prefs.isHapticModuleEnabled,
    cognitiveEnabled: prefs.isCognitiveModuleEnabled,
  );
}

@Riverpod(keepAlive: true)
class SunsetEngine extends _$SunsetEngine {
  Timer? _timer;
  bool _isPreviewMode = false;

  @override
  SunsetState build() {
    ref.watch(preferencesRevisionProvider);
    _startTimer();

    ref.onDispose(() {
      _timer?.cancel();
      timeDilation = 1.0;
    });

    final initial = _calculateProgress();
    _syncOutputs(initial);
    return initial;
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_isPreviewMode) return;
      final next = _calculateProgress();
      if (state != next) {
        state = next;
      }
      _syncOutputs(next);
    });
  }

  void _syncOutputs(SunsetState sunsetState, {bool isPreview = false}) {
    final prefs = ref.read(preferencesRepositoryProvider);
    final intensity = sunsetState.progress;

    if (prefs.isInteractionModuleEnabled && intensity > 0.0) {
      timeDilation = SunsetMath.interactionAnimationDuration(intensity);
    } else {
      timeDilation = 1.0;
    }

    if (intensity > 0.0 && !isPreview) {
      prefs.ensureActiveSessionStart(DateTime.now());
    }

    AccessibilityChannel.setSunsetIntensity(intensity, isPreview: isPreview);
  }

  SunsetState _calculateProgress([DateTime? nowOverride]) {
    final prefs = ref.read(preferencesRepositoryProvider);
    final now = nowOverride ?? DateTime.now();
    final durationMinutes = prefs.sunsetDurationMinutes;
    final preset = prefs.curvePreset;

    if (prefs.isSnoozedNow(now)) {
      return const SunsetIdle();
    }

    if (prefs.isManualSunsetActive) {
      final startTime = prefs.getManualSunsetStartTime();
      if (startTime != null) {
        final elapsedMinutes = now.difference(startTime).inSeconds / 60.0;
        if (elapsedMinutes <= 0) return const SunsetIdle();
        if (elapsedMinutes >= durationMinutes) return const SunsetComplete();
        final progress = SunsetMath.calculateSigmoidProgress(
          elapsedMinutes,
          durationMinutes,
          preset: preset,
        );
        return SunsetState.fromProgress(progress);
      }
    }

    if (!prefs.isAutoSunsetEnabled || prefs.isSkippedNow(now)) {
      return const SunsetIdle();
    }

    final bedtime = prefs.getEffectiveBedtime(now);
    if (bedtime == null) {
      return const SunsetIdle();
    }

    final nowMinutes = now.hour * 60 + now.minute + now.second / 60.0;
    final targetMinutes = bedtime.hour * 60.0 + bedtime.minute;

    final progress = SunsetMath.calculateProgressFromBedtime(
      nowMinutes: nowMinutes,
      targetMinutes: targetMinutes,
      sunsetDurationMinutes: durationMinutes,
      preset: preset,
    );

    return SunsetState.fromProgress(progress);
  }

  void setPreviewProgress(double progress) {
    _isPreviewMode = true;
    final next = SunsetState.fromProgress(progress);
    state = next;
    _syncOutputs(next, isPreview: true);
  }

  Future<void> stopPreview() async {
    _isPreviewMode = false;
    timeDilation = 1.0;
    final next = _calculateProgress();
    state = next;
    await AccessibilityChannel.setSunsetIntensity(
      next.progress,
      force: true,
      isPreview: false,
    );
    await AccessibilityChannel.syncSchedule();
  }

  Future<void> startManualSunset() async {
    _isPreviewMode = false;
    final prefs = ref.read(preferencesRepositoryProvider);
    await prefs.startManualSunset();
    final next = _calculateProgress();
    state = next;
    _syncOutputs(next);
    await AccessibilityChannel.syncSchedule();
    ref.read(preferencesRevisionProvider.notifier).bump();
    _startTimer();
  }

  /// Temporarily pauses dimming & cues for [minutes] without losing tonight's schedule.
  Future<void> snooze(int minutes) async {
    _isPreviewMode = false;
    final prefs = ref.read(preferencesRepositoryProvider);
    await prefs.snoozeForMinutes(minutes);
    timeDilation = 1.0;
    state = const SunsetIdle();
    await AccessibilityChannel.setSunsetIntensity(
      0.0,
      force: true,
      isPreview: false,
    );
    await AccessibilityChannel.syncSchedule();
    ref.read(preferencesRevisionProvider.notifier).bump();
  }

  /// Ends an active snooze immediately and resumes tonight's sunset.
  Future<void> resumeFromSnooze() async {
    _isPreviewMode = false;
    final prefs = ref.read(preferencesRepositoryProvider);
    await prefs.clearSnooze();
    final next = _calculateProgress();
    state = next;
    _syncOutputs(next);
    await AccessibilityChannel.syncSchedule();
    ref.read(preferencesRevisionProvider.notifier).bump();
  }

  Future<void> skipTonight() async {
    _isPreviewMode = false;
    final prefs = ref.read(preferencesRepositoryProvider);
    await prefs.stopManualSunset();
    await prefs.clearSnooze();
    await prefs.clearActiveSessionStart();

    final now = DateTime.now();
    final bedtime = prefs.getEffectiveBedtime(now);
    if (bedtime != null) {
      final windowEnd = SunsetMath.currentWindowEnd(
        now: now,
        bedtimeHour: bedtime.hour,
        bedtimeMinute: bedtime.minute,
      );
      await prefs.skipUntil(windowEnd);
    }

    timeDilation = 1.0;
    state = const SunsetIdle();
    await AccessibilityChannel.setSunsetIntensity(
      0.0,
      force: true,
      isPreview: false,
    );
    await AccessibilityChannel.syncSchedule();
    ref.read(preferencesRevisionProvider.notifier).bump();
  }

  Future<void> refreshSchedule() async {
    if (_isPreviewMode) return;
    final next = _calculateProgress();
    state = next;
    _syncOutputs(next);
    await AccessibilityChannel.syncSchedule();
  }

  Future<void> resetAll() async {
    _isPreviewMode = false;
    _timer?.cancel();
    timeDilation = 1.0;
    state = const SunsetIdle();
    await AccessibilityChannel.cancelAlarms();
    await AccessibilityChannel.setSunsetIntensity(
      0.0,
      force: true,
      isPreview: false,
    );
  }

  int elapsedWindDownMinutes() {
    final prefs = ref.read(preferencesRepositoryProvider);
    final start =
        prefs.getActiveSessionStart() ?? prefs.getManualSunsetStartTime();
    if (start != null) {
      final mins = DateTime.now().difference(start).inMinutes;
      if (mins > 0) {
        return mins.clamp(1, prefs.sunsetDurationMinutes * 2);
      }
    }
    return prefs.sunsetDurationMinutes;
  }
}
