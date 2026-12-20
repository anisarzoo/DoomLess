import 'dart:async';
import 'package:flutter/scheduler.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:doomless/features/settings/data/preferences_repository.dart';
import 'package:doomless/platform/android/accessibility_channel.dart';
import 'package:doomless/core/constants/sunset_math.dart';
import 'package:doomless/features/sunset_engine/domain/sunset_state.dart';
import 'package:doomless/features/sunset_engine/domain/sunset_intervention_bundle.dart';

part 'sunset_provider.g.dart';

/// Computes multi-sensory intervention parameters from the active sunset state
/// and current module toggle settings.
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

/// Core state machine orchestrating scheduled, manual, and preview sunset curves.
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

    // Smoothly apply in-app time dilation (1.0x -> 2.5x) only when Interaction Layer is enabled.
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

    if (prefs.isManualSunsetActive) {
      final startTime = prefs.getManualSunsetStartTime();
      if (startTime != null) {
        final elapsedMinutes = now.difference(startTime).inSeconds / 60.0;
        if (elapsedMinutes <= 0) return const SunsetIdle();
        if (elapsedMinutes >= durationMinutes) return const SunsetComplete();
        final progress = SunsetMath.calculateSigmoidProgress(
          elapsedMinutes,
          durationMinutes,
        );
        return SunsetState.fromProgress(progress);
      }
    }

    if (!prefs.isAutoSunsetEnabled || prefs.isSkippedNow(now)) {
      return const SunsetIdle();
    }

    final bedtime = prefs.getBedtime();
    if (bedtime == null) {
      return const SunsetIdle();
    }

    final nowMinutes = now.hour * 60 + now.minute + now.second / 60.0;
    final targetMinutes = bedtime.hour * 60.0 + bedtime.minute;

    final progress = SunsetMath.calculateProgressFromBedtime(
      nowMinutes: nowMinutes,
      targetMinutes: targetMinutes,
      sunsetDurationMinutes: durationMinutes,
    );

    return SunsetState.fromProgress(progress);
  }

  /// Drives an interactive preview without altering the saved schedule.
  void setPreviewProgress(double progress) {
    _isPreviewMode = true;
    final next = SunsetState.fromProgress(progress);
    state = next;
    _syncOutputs(next, isPreview: true);
  }

  /// Exits preview mode and restores the real scheduled or manual sunset state.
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

  /// Starts an immediate manual sunset wind-down using the configured duration.
  Future<void> startManualSunset() async {
    _isPreviewMode = false;
    final prefs = ref.read(preferencesRepositoryProvider);
    await prefs.startManualSunset();
    final next = _calculateProgress();
    state = next;
    _syncOutputs(next);
    await AccessibilityChannel.syncSchedule();
    _startTimer();
  }

  /// Stops an active sunset for tonight (both manual and scheduled auto-sunset)
  /// without deleting the user's nightly bedtime target.
  Future<void> skipTonight() async {
    _isPreviewMode = false;
    final prefs = ref.read(preferencesRepositoryProvider);
    await prefs.stopManualSunset();
    await prefs.clearActiveSessionStart();

    final bedtime = prefs.getBedtime();
    if (bedtime != null) {
      final windowEnd = SunsetMath.currentWindowEnd(
        now: DateTime.now(),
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

  /// Re-evaluates schedule after bedtime/duration/toggle changes and syncs native alarms.
  Future<void> refreshSchedule() async {
    if (_isPreviewMode) return;
    final next = _calculateProgress();
    state = next;
    _syncOutputs(next);
    await AccessibilityChannel.syncSchedule();
  }

  /// Stops active state cleanly after clearing all user data.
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

  /// Computes actual elapsed wind-down minutes for sleep logging.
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
