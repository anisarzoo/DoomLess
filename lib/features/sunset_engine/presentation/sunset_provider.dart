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

  double progress = 0.0;
  if (sunsetState is SunsetActive) {
    progress = sunsetState.progress;
  } else if (sunsetState is SunsetComplete) {
    progress = 1.0;
  }

  return SunsetInterventionBundle.fromProgress(
    progress,
    visualEnabled: prefs.isVisualModuleEnabled,
    interactionEnabled: prefs.isInteractionModuleEnabled,
    audioEnabled: prefs.isAudioModuleEnabled,
    hapticEnabled: prefs.isHapticModuleEnabled,
    cognitiveEnabled: prefs.isCognitiveModuleEnabled,
  );
}

@riverpod
class SunsetEngine extends _$SunsetEngine {
  Timer? _timer;

  bool _isPreviewMode = false;

  @override
  SunsetState build() {
    _startTimer();

    ref.onDispose(() {
      _timer?.cancel();
    });

    final initial = _calculateProgress();
    _syncAccessibilityOverlay(initial);
    return initial;
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_isPreviewMode) return;
      final progress = _calculateProgress();
      if (state != progress) {
        state = progress;
      }
      _syncAccessibilityOverlay(progress);
    });
  }

  void _syncAccessibilityOverlay(SunsetState sunsetState) {
    double intensity = 0.0;
    if (sunsetState is SunsetActive) {
      intensity = sunsetState.progress;
    } else if (sunsetState is SunsetComplete) {
      intensity = 1.0;
    }
    timeDilation = intensity > 0.0 ? (1.5 + (intensity * 1.5)) : 1.0;
    AccessibilityChannel.setSunsetIntensity(intensity);
  }

  SunsetState _calculateProgress() {
    final prefs = ref.read(preferencesRepositoryProvider);
    final now = DateTime.now();
    final durationMinutes = prefs.sunsetDurationMinutes;

    if (prefs.isManualSunsetActive) {
      final startTime = prefs.getManualSunsetStartTime();
      if (startTime != null) {
        final elapsedMinutes = now.difference(startTime).inSeconds / 60.0;
        
        if (elapsedMinutes <= 0) return const SunsetIdle();
        if (elapsedMinutes >= durationMinutes) return const SunsetComplete();
        final progress = SunsetMath.calculateSigmoidProgress(elapsedMinutes, durationMinutes);
        if (progress >= 1.0) return const SunsetComplete();
        return SunsetActive(progress);
      }
    }

    final bedtime = prefs.getBedtime();
    if (bedtime == null) {
      AccessibilityChannel.setSunsetIntensity(0.0);
      return const SunsetIdle();
    }

    final nowMinutes = now.hour * 60 + now.minute + now.second / 60.0;
    var targetMinutes = bedtime.hour * 60.0 + bedtime.minute;

    final progress = SunsetMath.calculateProgressFromBedtime(
      nowMinutes: nowMinutes,
      targetMinutes: targetMinutes,
      sunsetDurationMinutes: durationMinutes,
    );
    
    if (progress <= 0.0) return const SunsetIdle();
    if (progress >= 1.0) return const SunsetComplete();
    return SunsetActive(progress);
  }

  void setPreviewProgress(double progress) {
    _isPreviewMode = true;
    final clamped = progress.clamp(0.0, 1.0);
    state = clamped <= 0.0
        ? const SunsetIdle()
        : clamped >= 1.0
            ? const SunsetComplete()
            : SunsetActive(clamped);
    _syncAccessibilityOverlay(state);
  }

  void stopPreview() {
    _isPreviewMode = false;
    timeDilation = 1.0;
    AccessibilityChannel.setSunsetIntensity(0.0, force: true);
    state = _calculateProgress();
    _syncAccessibilityOverlay(state);
  }

  void setProgress(double progress) {
    if (progress <= 0.0) {
      state = const SunsetIdle();
    } else if (progress >= 1.0) {
      state = const SunsetComplete();
    } else {
      state = SunsetActive(progress);
    }
    _syncAccessibilityOverlay(state);
  }

  Future<void> startManualSunset() async {
    _isPreviewMode = false;
    await ref.read(preferencesRepositoryProvider).startManualSunset();
    state = _calculateProgress();
    _syncAccessibilityOverlay(state);
    _startTimer();
  }

  Future<void> stopManualSunset() async {
    _isPreviewMode = false;
    await ref.read(preferencesRepositoryProvider).stopManualSunset();
    await AccessibilityChannel.setSunsetIntensity(0.0, force: true);
    state = _calculateProgress();
    _syncAccessibilityOverlay(state);
  }

  Future<void> cancelSunset() async {
    _isPreviewMode = false;
    final prefs = ref.read(preferencesRepositoryProvider);
    await prefs.stopManualSunset();
    await prefs.clearBedtime();
    timeDilation = 1.0;
    await AccessibilityChannel.setSunsetIntensity(0.0, force: true);
    _timer?.cancel();
    state = const SunsetIdle();
  }

  void stopSunset() {
    _isPreviewMode = false;
    _timer?.cancel();
    timeDilation = 1.0;
    AccessibilityChannel.setSunsetIntensity(0.0, force: true);
    state = const SunsetIdle();
  }
}
