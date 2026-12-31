import 'dart:async';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:doomless/features/sunset_engine/presentation/sunset_provider.dart';
import 'package:doomless/features/settings/data/journal_backup.dart';
import 'package:doomless/features/settings/data/preferences_repository.dart';
import 'package:doomless/features/settings/presentation/settings_screen.dart';
import 'package:doomless/core/constants/sunset_math.dart';
import 'package:doomless/core/database/doomless_database.dart';
import 'package:doomless/core/logging/app_logger.dart';
import 'package:doomless/core/theme/color_tokens.dart';
import 'package:doomless/core/theme/dusk_canvas.dart';
import 'package:doomless/core/theme/editorial_widgets.dart';
import 'package:doomless/core/theme/text_styles.dart';
import 'package:doomless/platform/android/accessibility_channel.dart';
import 'package:doomless/features/sleep_companion/presentation/sleep_companion_screen.dart';
import 'views/rhythm_view.dart';
import 'widgets/accessibility_sheet.dart';
import 'widgets/circadian_arc_card.dart';
import 'widgets/floating_dock.dart';
import 'widgets/science_sheet.dart';

/// Main circadian dashboard hosting Tonight, Rhythm, and Settings views.
class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _ambientGlowController;
  bool _hasAccessibilityPermission = true;
  bool _isCharging = false;
  Timer? _clockRefreshTimer;
  int _currentNavIndex = 0;

  bool _isPreviewActive = false;
  int _previewSecondsLeft = 30;
  Timer? _previewTimer;
  bool _isScrubbing = false;
  double _scrubValue = 0.0;
  int _lastScrubPhase = -1;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _ambientGlowController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 6),
    );
    _checkPermissions();
    _syncNativeAutoLogs();

    _clockRefreshTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) {
        _checkCharging();
        setState(() {});
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (reduceMotion) {
      _ambientGlowController.stop();
    } else if (!_ambientGlowController.isAnimating) {
      _ambientGlowController.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ambientGlowController.dispose();
    _clockRefreshTimer?.cancel();
    _previewTimer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkPermissions();
      _syncNativeAutoLogs();
    }
  }

  Future<void> _checkPermissions() async {
    final hasPerm = await AccessibilityChannel.isAccessibilityEnabled();
    final charging = await AccessibilityChannel.isDeviceCharging();
    if (mounted) {
      setState(() {
        _hasAccessibilityPermission = hasPerm;
        _isCharging = charging;
      });
    }
  }

  Future<void> _checkCharging() async {
    final charging = await AccessibilityChannel.isDeviceCharging();
    if (mounted && charging != _isCharging) {
      setState(() => _isCharging = charging);
    }
  }

  Future<void> _syncNativeAutoLogs() async {
    try {
      final inserted = await syncPendingNativeAutoLogs(
        db: ref.read(doomlessDatabaseProvider),
        prefs: ref.read(preferencesRepositoryProvider),
      );
      if (inserted > 0 && mounted) {
        ref.read(preferencesRevisionProvider.notifier).bump();
      }
    } catch (e) {
      appLogger.d('Skipping native auto-log sync: $e');
    }
  }

  int _phaseBucket(double value) {
    if (value < 0.01) return 0;
    if (value < 0.35) return 1;
    if (value < 0.75) return 2;
    if (value < 0.99) return 3;
    return 4;
  }

  void _startSunsetPreview() {
    setState(() {
      _isPreviewActive = true;
      _previewSecondsLeft = 30;
    });

    HapticFeedback.mediumImpact();
    ref.read(sunsetEngineProvider.notifier).setPreviewProgress(0.05);

    _previewTimer?.cancel();
    _previewTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() => _previewSecondsLeft--);

      if (_previewSecondsLeft <= 0) {
        _stopSunsetPreview();
      } else {
        final simulatedProgress = (30 - _previewSecondsLeft) / 30.0;
        ref
            .read(sunsetEngineProvider.notifier)
            .setPreviewProgress(simulatedProgress);
      }
    });
  }

  Future<void> _stopSunsetPreview() async {
    _previewTimer?.cancel();
    _previewTimer = null;
    if (mounted) {
      setState(() {
        _isPreviewActive = false;
        _previewSecondsLeft = 30;
      });
    }
    HapticFeedback.lightImpact();
    await ref.read(sunsetEngineProvider.notifier).stopPreview();
  }

  Future<void> _pickBedtime(
    BuildContext context,
    DateTime? currentBedtime,
  ) async {
    final initialDateTime = currentBedtime ?? DateTime.now();
    var tempTime = initialDateTime;

    final selectedTime = await showModalBottomSheet<DateTime>(
      context: context,
      backgroundColor: ColorTokens.surface,
      barrierColor: ColorTokens.backgroundDeep.withValues(alpha: 0.72),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      builder: (BuildContext context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 14, 24, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 36,
                  height: 3.5,
                  decoration: BoxDecoration(
                    color: ColorTokens.textPrimary.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  'Bedtime Target',
                  style: TextStyles.fraunces(
                    fontSize: 24,
                    fontWeight: FontWeight.w400,
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 184,
                  child: CupertinoTheme(
                    data: CupertinoThemeData(
                      brightness: Brightness.dark,
                      textTheme: CupertinoTextThemeData(
                        dateTimePickerTextStyle: TextStyles.fraunces(
                          color: ColorTokens.champagne,
                          fontSize: 24,
                          fontWeight: FontWeight.w400,
                          tabular: true,
                        ),
                      ),
                    ),
                    child: CupertinoDatePicker(
                      mode: CupertinoDatePickerMode.time,
                      initialDateTime: initialDateTime,
                      onDateTimeChanged: (DateTime newDateTime) {
                        tempTime = newDateTime;
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    onPressed: () => Navigator.of(context).pop(tempTime),
                    child: const Text('Save Bedtime'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (selectedTime != null) {
      await ref
          .read(preferencesRepositoryProvider)
          .setBedtime(selectedTime.hour, selectedTime.minute);
      ref.read(preferencesRevisionProvider.notifier).bump();
      await ref.read(sunsetEngineProvider.notifier).refreshSchedule();
    }
  }

  String _getPhaseTitle(double intensity, bool isSkipped, bool isSnoozed) {
    if (isSnoozed) return 'Snoozed';
    if (isSkipped) return 'Paused Tonight';
    if (intensity <= 0.0) return 'Daylight';
    if (intensity < 0.35) return 'Golden Hour';
    if (intensity < 0.75) return 'Twilight';
    if (intensity < 0.99) return 'Nightfall';
    return 'Ready for Rest';
  }

  String _getPhaseSubtitle(double intensity, bool isSkipped, bool isSnoozed) {
    if (isSnoozed) {
      return 'Taking a short breather. Soft dimming resumes automatically.';
    }
    if (isSkipped) {
      return 'Tonight’s sunset is paused. Tomorrow’s schedule stays ready.';
    }
    if (intensity <= 0.0) {
      return 'Everything is clear and bright until your evening softens.';
    }
    if (intensity < 0.35) {
      return 'Warm amber light is gently easing your eyes into evening.';
    }
    if (intensity < 0.75) {
      return 'Screen dimming and quiet scroll friction are softly engaging.';
    }
    if (intensity < 0.99) {
      return 'Deep twilight stillness — your phone is slowing down with you.';
    }
    return 'Your sunset is complete. The night is quiet.';
  }

  @override
  Widget build(BuildContext context) {
    final bundle = ref.watch(sunsetInterventionBundleProvider);
    final intensity = bundle.progress;
    final prefsRepo = ref.watch(preferencesRepositoryProvider);
    final bedtime = prefsRepo.getEffectiveBedtime();
    final duration = prefsRepo.sunsetDurationMinutes;
    final isSkipped = prefsRepo.isSkippedNow();
    final isSnoozed = prefsRepo.isSnoozedNow();
    final snoozeMinutesLeft = prefsRepo.snoozeRemainingMinutes();
    final warmthTone = prefsRepo.warmthTone;
    final maxDimPercent = prefsRepo.maxDimPercent;
    final timeString = bedtime != null
        ? TimeOfDay.fromDateTime(bedtime).format(context)
        : 'Not set';

    String? countdownLabel;
    if (isSnoozed) {
      countdownLabel = 'Snoozed • ${snoozeMinutesLeft}m left';
    } else if (intensity <= 0.0 && !isSkipped && bedtime != null) {
      final minsUntil = SunsetMath.minutesUntilSunsetStart(
        now: DateTime.now(),
        bedtimeHour: bedtime.hour,
        bedtimeMinute: bedtime.minute,
        sunsetDurationMinutes: duration,
      );
      if (minsUntil != null) {
        countdownLabel = 'Starts in ${SunsetMath.formatCountdown(minsUntil)}';
      }
    }

    if (intensity >= 1.0 &&
        bundle.cognitive.isEnabled &&
        !_isPreviewActive &&
        !_isScrubbing) {
      return const SleepCompanionScreen();
    }

    final bottomInset = MediaQuery.of(context).padding.bottom;
    final showInAppPreviewOverlay =
        !_hasAccessibilityPermission &&
        (_isPreviewActive || _isScrubbing) &&
        intensity > 0.0;
    final previewWarmAlpha = (intensity * warmthTone.maxAlpha).round().clamp(
      0,
      255,
    );
    final previewDimAlpha = (intensity * maxDimPercent * 255).round().clamp(
      0,
      220,
    );

    return Scaffold(
      backgroundColor: ColorTokens.background,
      body: DuskCanvas(
        mood: intensity > 0 ? DuskMood.activeSunset : DuskMood.evening,
        intensity: intensity,
        child: Stack(
          children: [
            SafeArea(
              bottom: false,
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 14, 24, 8),
                    child: Row(
                      children: [
                        SvgPicture.asset(
                          'assets/svg/brand_mark.svg',
                          width: 30,
                          height: 30,
                        ),
                        const SizedBox(width: 10),
                        Text(
                          'DoomLess',
                          style: TextStyles.fraunces(
                            fontSize: 21,
                            fontWeight: FontWeight.w500,
                            letterSpacing: -0.4,
                          ),
                        ),
                        const Spacer(),
                        if (_currentNavIndex == 0 && bedtime != null)
                          Text(
                            '${duration}m curve',
                            style: TextStyles.dmSans(
                              fontSize: 12,
                              letterSpacing: 0.4,
                              color: ColorTokens.textTertiary,
                              tabular: true,
                            ),
                          ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 300),
                      switchInCurve: Curves.easeInOutCubic,
                      switchOutCurve: Curves.easeInOutCubic,
                      child: KeyedSubtree(
                        key: ValueKey(_currentNavIndex),
                        child: _buildCurrentTab(
                          intensity: intensity,
                          timeString: timeString,
                          bedtime: bedtime,
                          durationMinutes: duration,
                          isSkipped: isSkipped,
                          isSnoozed: isSnoozed,
                          snoozeMinutesLeft: snoozeMinutesLeft,
                          countdownLabel: countdownLabel,
                          mindfulPrompt: bundle.cognitive.mindfulPrompt,
                          bottomPadding: bottomInset + 104,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Positioned(
              left: 24,
              right: 24,
              bottom: bottomInset > 0 ? bottomInset + 12 : 20,
              child: FloatingDock(
                currentIndex: _currentNavIndex,
                onSelect: (idx) => setState(() => _currentNavIndex = idx),
              ),
            ),
            if (showInAppPreviewOverlay) ...[
              Positioned.fill(
                child: IgnorePointer(
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      ColoredBox(
                        color: Color.fromARGB(
                          previewWarmAlpha,
                          warmthTone.red,
                          warmthTone.green,
                          warmthTone.blue,
                        ),
                      ),
                      ColoredBox(
                        color: Color.fromARGB(previewDimAlpha, 0, 0, 0),
                      ),
                    ],
                  ),
                ),
              ),
              Positioned(
                top: MediaQuery.of(context).padding.top + 58,
                left: 24,
                right: 24,
                child: IgnorePointer(
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: ColorTokens.surface.withValues(alpha: 0.9),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Text(
                        'In-app preview • Enable Accessibility for all apps',
                        style: TextStyles.dmSans(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          color: ColorTokens.champagne,
                          height: 1.2,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildCurrentTab({
    required double intensity,
    required String timeString,
    required DateTime? bedtime,
    required int durationMinutes,
    required bool isSkipped,
    required bool isSnoozed,
    required int snoozeMinutesLeft,
    required String? countdownLabel,
    required String mindfulPrompt,
    required double bottomPadding,
  }) {
    switch (_currentNavIndex) {
      case 1:
        return RhythmView(bottomPadding: bottomPadding);
      case 2:
        return SettingsScreen(bottomPadding: bottomPadding);
      case 0:
      default:
        return SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: EdgeInsets.fromLTRB(24.0, 10.0, 24.0, bottomPadding),
          child: Column(
            children: [
              if (!_hasAccessibilityPermission)
                GestureDetector(
                  onTap: () => showAccessibilityGuidanceSheet(context),
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 16),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 14,
                    ),
                    decoration: BoxDecoration(
                      color: ColorTokens.primaryAccent.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.accessibility_new_outlined,
                          color: ColorTokens.primaryAccent,
                          size: 20,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Enable Screen Dimming',
                                style: TextStyles.dmSans(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: ColorTokens.champagne,
                                  height: 1.3,
                                ),
                              ),
                              Text(
                                'Tap to switch on the gentle Accessibility overlay.',
                                style: TextStyles.dmSans(
                                  fontSize: 12,
                                  color: ColorTokens.textSecondary,
                                  height: 1.35,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Icon(
                          Icons.chevron_right_rounded,
                          size: 18,
                          color: ColorTokens.primaryAccent,
                        ),
                      ],
                    ),
                  ),
                ),
              if (isSnoozed)
                Container(
                  margin: const EdgeInsets.only(bottom: 14),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: ColorTokens.primaryAccent.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.snooze_rounded,
                        size: 18,
                        color: ColorTokens.primaryAccent,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Snoozed • ${snoozeMinutesLeft}m left',
                          style: TextStyles.dmSans(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: ColorTokens.champagne,
                            tabular: true,
                          ),
                        ),
                      ),
                      GestureDetector(
                        onTap: () => ref
                            .read(sunsetEngineProvider.notifier)
                            .resumeFromSnooze(),
                        child: Text(
                          'Resume Now',
                          style: TextStyles.dmSans(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: ColorTokens.primaryAccent,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              if (_isCharging &&
                  intensity >= 0.5 &&
                  !_isPreviewActive &&
                  !_isScrubbing &&
                  !isSnoozed)
                GestureDetector(
                  onTap: () {
                    Navigator.of(context).push(
                      PageRouteBuilder(
                        pageBuilder: (_, _, _) => const SleepCompanionScreen(),
                        transitionsBuilder: (_, anim, _, child) =>
                            FadeTransition(opacity: anim, child: child),
                      ),
                    );
                  },
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 14),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: ColorTokens.success.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.battery_charging_full_outlined,
                          size: 17,
                          color: ColorTokens.success,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Charging — open Bedside Clock Mode',
                            style: TextStyles.dmSans(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: ColorTokens.champagne,
                            ),
                          ),
                        ),
                        const Icon(
                          Icons.chevron_right_rounded,
                          size: 18,
                          color: ColorTokens.success,
                        ),
                      ],
                    ),
                  ),
                ),
              if (_isPreviewActive)
                Container(
                  margin: const EdgeInsets.only(bottom: 14),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 11,
                  ),
                  decoration: BoxDecoration(
                    color: ColorTokens.primaryAccent.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Row(
                    children: [
                      const SizedBox(
                        width: 13,
                        height: 13,
                        child: CircularProgressIndicator(
                          strokeWidth: 1.8,
                          color: ColorTokens.champagne,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Previewing sunset • ${_previewSecondsLeft}s left',
                          style: TextStyles.dmSans(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: ColorTokens.champagne,
                            tabular: true,
                          ),
                        ),
                      ),
                      GestureDetector(
                        onTap: _stopSunsetPreview,
                        child: Text(
                          'Stop',
                          style: TextStyles.dmSans(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: ColorTokens.primaryAccent,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 8),
              CircadianArcCard(
                progress: intensity,
                timeString: timeString,
                glowAnimation: _ambientGlowController,
                phaseTitle: _getPhaseTitle(intensity, isSkipped, isSnoozed),
                phaseSubtitle: _getPhaseSubtitle(
                  intensity,
                  isSkipped,
                  isSnoozed,
                ),
                isSnoozed: isSnoozed,
                isSkipped: isSkipped,
                countdownLabel: countdownLabel,
                mindfulPrompt: mindfulPrompt,
                onTap: () => showLiveScienceSheet(context),
              ),
              const SizedBox(height: 10),
              Center(
                child: Text(
                  'Tap dial to inspect live parameters',
                  style: TextStyles.dmSans(
                    fontSize: 11,
                    color: ColorTokens.textTertiary,
                    height: 1.2,
                  ),
                ),
              ),
              const SizedBox(height: 20),
              TonalSurface(
                radius: 22,
                child: InkWell(
                  onTap: () => _pickBedtime(context, bedtime),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 16,
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: ColorTokens.primaryAccent.withValues(
                              alpha: 0.1,
                            ),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.bedtime_outlined,
                            color: ColorTokens.primaryAccent,
                            size: 19,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'NIGHTLY TARGET',
                                style: TextStyles.dmSans(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 1.5,
                                  color: ColorTokens.textTertiary,
                                  height: 1.2,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                bedtime != null
                                    ? '$timeString  •  starts ${durationMinutes}m prior'
                                    : 'Choose your bedtime',
                                style: TextStyles.dmSans(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                  color: ColorTokens.textPrimary,
                                  tabular: true,
                                  height: 1.3,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Icon(
                          Icons.chevron_right_rounded,
                          color: ColorTokens.textTertiary,
                          size: 20,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: SizedBox(
                      height: 54,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          backgroundColor: intensity > 0
                              ? ColorTokens.surfaceElevated
                              : ColorTokens.primaryAccent,
                          foregroundColor: intensity > 0
                              ? ColorTokens.champagne
                              : ColorTokens.background,
                        ),
                        onPressed: () {
                          if (_isPreviewActive) {
                            _stopSunsetPreview();
                            return;
                          }
                          if (isSnoozed) {
                            ref
                                .read(sunsetEngineProvider.notifier)
                                .resumeFromSnooze();
                          } else if (intensity > 0) {
                            ref
                                .read(sunsetEngineProvider.notifier)
                                .skipTonight();
                          } else {
                            if (!_hasAccessibilityPermission) {
                              showAccessibilityGuidanceSheet(context);
                              return;
                            }
                            ref
                                .read(sunsetEngineProvider.notifier)
                                .startManualSunset();
                          }
                        },
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                intensity > 0
                                    ? Icons.pause_circle_outline_rounded
                                    : Icons.wb_twilight_outlined,
                                size: 19,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                isSnoozed
                                    ? 'Resume Now'
                                    : intensity > 0
                                    ? 'Pause Tonight'
                                    : isSkipped
                                    ? 'Resume Sunset'
                                    : 'Start Sunset',
                                style: TextStyles.dmSans(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                  height: 1.1,
                                  color: intensity > 0
                                      ? ColorTokens.champagne
                                      : ColorTokens.background,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (intensity <= 0 &&
                      !isSnoozed &&
                      !_isPreviewActive &&
                      !_isScrubbing) ...[
                    const SizedBox(width: 10),
                    SizedBox(
                      height: 54,
                      child: TextButton(
                        style: TextButton.styleFrom(
                          backgroundColor: ColorTokens.surface,
                          foregroundColor: ColorTokens.textPrimary,
                          padding: const EdgeInsets.symmetric(horizontal: 18),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(18),
                          ),
                        ),
                        onPressed: _startSunsetPreview,
                        child: Row(
                          children: [
                            const Icon(
                              Icons.play_circle_outline_rounded,
                              size: 18,
                              color: ColorTokens.primaryAccent,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              '30s Demo',
                              style: TextStyles.dmSans(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                                height: 1.1,
                                color: ColorTokens.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              if (intensity > 0 &&
                  !isSnoozed &&
                  !_isPreviewActive &&
                  !_isScrubbing) ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextButton.icon(
                        style: TextButton.styleFrom(
                          backgroundColor: ColorTokens.surfaceSubtle,
                          foregroundColor: ColorTokens.textSecondary,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        onPressed: () {
                          HapticFeedback.selectionClick();
                          ref.read(sunsetEngineProvider.notifier).snooze(15);
                        },
                        icon: const Icon(Icons.snooze_rounded, size: 16),
                        label: const Text('Snooze 15m'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextButton.icon(
                        style: TextButton.styleFrom(
                          backgroundColor: ColorTokens.surfaceSubtle,
                          foregroundColor: ColorTokens.textSecondary,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        onPressed: () {
                          HapticFeedback.selectionClick();
                          ref.read(sunsetEngineProvider.notifier).snooze(30);
                        },
                        icon: const Icon(Icons.snooze_rounded, size: 16),
                        label: const Text('Snooze 30m'),
                      ),
                    ),
                  ],
                ),
              ],
              if (!_isPreviewActive) ...[
                const SizedBox(height: 14),
                TonalSurface(
                  color: ColorTokens.surfaceSubtle,
                  radius: 20,
                  padding: const EdgeInsets.fromLTRB(18, 12, 18, 8),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          const EyebrowLabel(
                            'Curve Scrubber',
                            padding: EdgeInsets.zero,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Align(
                              alignment: Alignment.centerRight,
                              child: _isScrubbing
                                  ? GestureDetector(
                                      onTap: () async {
                                        setState(() {
                                          _isScrubbing = false;
                                          _scrubValue = 0.0;
                                          _lastScrubPhase = -1;
                                        });
                                        await ref
                                            .read(sunsetEngineProvider.notifier)
                                            .stopPreview();
                                      },
                                      child: Text(
                                        'Done',
                                        style: TextStyles.dmSans(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: ColorTokens.primaryAccent,
                                        ),
                                      ),
                                    )
                                  : Text(
                                      _hasAccessibilityPermission
                                          ? 'Drag to preview'
                                          : 'In-app preview',
                                      overflow: TextOverflow.ellipsis,
                                      maxLines: 1,
                                      style: TextStyles.dmSans(
                                        fontSize: 11,
                                        color: ColorTokens.textTertiary,
                                      ),
                                    ),
                            ),
                          ),
                        ],
                      ),
                      Slider(
                        value: _isScrubbing ? _scrubValue : intensity,
                        min: 0.0,
                        max: 1.0,
                        onChangeStart: (v) {
                          setState(() {
                            _isScrubbing = true;
                            _scrubValue = v;
                            _lastScrubPhase = _phaseBucket(v);
                          });
                        },
                        onChanged: (v) {
                          final bucket = _phaseBucket(v);
                          if (bucket != _lastScrubPhase) {
                            HapticFeedback.selectionClick();
                            _lastScrubPhase = bucket;
                          }
                          setState(() {
                            _isScrubbing = true;
                            _scrubValue = v;
                          });
                          ref
                              .read(sunsetEngineProvider.notifier)
                              .setPreviewProgress(v);
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        );
    }
  }
}
