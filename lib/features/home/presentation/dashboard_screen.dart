import 'dart:async';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:doomless/features/sunset_engine/presentation/sunset_provider.dart';
import 'package:doomless/features/settings/data/preferences_repository.dart';
import 'package:doomless/features/settings/presentation/settings_screen.dart';
import 'package:doomless/core/theme/color_tokens.dart';
import 'package:doomless/core/theme/text_styles.dart';
import 'package:doomless/platform/android/accessibility_channel.dart';
import 'package:doomless/features/sleep_companion/presentation/sleep_companion_screen.dart';
import 'views/rhythm_view.dart';
import 'widgets/accessibility_sheet.dart';
import 'widgets/circadian_arc_card.dart';
import 'widgets/floating_dock.dart';

/// Main circadian dashboard hosting Tonight, Rhythm, and Settings tabs.
class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _ambientGlowController;
  bool _hasAccessibilityPermission = true;
  Timer? _clockRefreshTimer;
  int _currentNavIndex = 0;

  bool _isPreviewActive = false;
  int _previewSecondsLeft = 30;
  Timer? _previewTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _ambientGlowController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 5),
    );
    _checkPermissions();

    _clockRefreshTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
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
    }
  }

  Future<void> _checkPermissions() async {
    final hasPerm = await AccessibilityChannel.isAccessibilityEnabled();
    if (mounted) {
      setState(() {
        _hasAccessibilityPermission = hasPerm;
      });
    }
  }

  void _startSunsetPreview() {
    if (!_hasAccessibilityPermission) {
      showAccessibilityGuidanceSheet(context);
      return;
    }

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
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (BuildContext context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: ColorTokens.surfaceBorder,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Set Bedtime Target',
                  style: TextStyles.fraunces(
                    fontSize: 22,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  height: 180,
                  child: CupertinoTheme(
                    data: CupertinoThemeData(
                      brightness: Brightness.dark,
                      textTheme: CupertinoTextThemeData(
                        dateTimePickerTextStyle: TextStyles.dmSans(
                          color: ColorTokens.textPrimary,
                          fontSize: 22,
                          fontWeight: FontWeight.w600,
                          height: 1.2,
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
                    child: const Text('Save Bedtime Target'),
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

  String _getPhaseTitle(double intensity, bool isSkipped) {
    if (isSkipped) return 'Paused Tonight';
    if (intensity <= 0.0) return 'Daylight Balance';
    if (intensity < 0.35) return 'Golden Hour';
    if (intensity < 0.75) return 'Twilight Phase';
    if (intensity < 0.99) return 'Nightfall Descent';
    return 'Sleep Readiness';
  }

  String _getPhaseSubtitle(double intensity, bool isSkipped) {
    if (isSkipped) {
      return 'Tonight’s sunset is paused. Tomorrow’s schedule stays ready.';
    }
    if (intensity <= 0.0) {
      return 'Screen crisp & clear • Awaiting tonight’s wind-down';
    }
    if (intensity < 0.35) {
      return 'Gentle amber warmth • Your evening is starting to soften';
    }
    if (intensity < 0.75) {
      return 'Screen softening • Scroll friction subtly engaging';
    }
    if (intensity < 0.99) {
      return 'Deep twilight dim • Phone feels slow & unstimulating';
    }
    return 'Sunset complete • Ready for restful sleep';
  }

  @override
  Widget build(BuildContext context) {
    final bundle = ref.watch(sunsetInterventionBundleProvider);
    final intensity = bundle.progress;
    final prefsRepo = ref.watch(preferencesRepositoryProvider);
    final bedtime = prefsRepo.getBedtime();
    final isSkipped = prefsRepo.isSkippedNow();
    final timeString = bedtime != null
        ? TimeOfDay.fromDateTime(bedtime).format(context)
        : 'Not set';

    if (intensity >= 1.0 && bundle.cognitive.isEnabled && !_isPreviewActive) {
      return const SleepCompanionScreen();
    }

    final bottomInset = MediaQuery.of(context).padding.bottom;

    return Scaffold(
      backgroundColor: ColorTokens.background,
      body: Stack(
        children: [
          Positioned(
            top: -100,
            left: MediaQuery.of(context).size.width / 2 - 160,
            child: Container(
              width: 320,
              height: 320,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    (intensity > 0
                            ? ColorTokens.secondaryAccent
                            : ColorTokens.primaryAccent)
                        .withValues(alpha: intensity > 0 ? 0.12 : 0.07),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
          SafeArea(
            bottom: false,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24.0,
                    vertical: 12.0,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: ColorTokens.surface,
                          border: Border.all(color: ColorTokens.surfaceBorder),
                        ),
                        child: const Icon(
                          Icons.wb_twilight_outlined,
                          size: 20,
                          color: ColorTokens.primaryAccent,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        'DoomLess',
                        style: TextStyles.fraunces(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: _buildCurrentTab(
                    intensity: intensity,
                    timeString: timeString,
                    bedtime: bedtime,
                    isSkipped: isSkipped,
                    mindfulPrompt: bundle.cognitive.mindfulPrompt,
                    bottomPadding: bottomInset + 96,
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            left: 24,
            right: 24,
            bottom: mathBottomOffset(bottomInset),
            child: FloatingDock(
              currentIndex: _currentNavIndex,
              onSelect: (idx) => setState(() => _currentNavIndex = idx),
            ),
          ),
        ],
      ),
    );
  }

  double mathBottomOffset(double bottomInset) =>
      bottomInset > 0 ? bottomInset + 12 : 20;

  Widget _buildCurrentTab({
    required double intensity,
    required String timeString,
    required DateTime? bedtime,
    required bool isSkipped,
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
          padding: EdgeInsets.fromLTRB(24.0, 8.0, 24.0, bottomPadding),
          child: Column(
            children: [
              const SizedBox(height: 8),
              if (!_hasAccessibilityPermission)
                GestureDetector(
                  onTap: () => showAccessibilityGuidanceSheet(context),
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 16),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: ColorTokens.primaryAccent.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: ColorTokens.primaryAccent.withValues(alpha: 0.4),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.accessibility_new_outlined,
                          color: ColorTokens.primaryAccent,
                          size: 22,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Enable Screen Dimming',
                                style: TextStyles.dmSans(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: ColorTokens.textPrimary,
                                  height: 1.3,
                                ),
                              ),
                              Text(
                                'Tap to turn on the Accessibility overlay.',
                                style: TextStyles.dmSans(
                                  fontSize: 12,
                                  color: ColorTokens.textSecondary,
                                  height: 1.4,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Icon(
                          Icons.chevron_right_rounded,
                          size: 20,
                          color: ColorTokens.primaryAccent,
                        ),
                      ],
                    ),
                  ),
                ),
              if (_isPreviewActive)
                Container(
                  margin: const EdgeInsets.only(bottom: 16),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: ColorTokens.primaryAccent.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: ColorTokens.primaryAccent.withValues(alpha: 0.5),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: ColorTokens.primaryAccent,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            'Previewing Sunset • ${_previewSecondsLeft}s left',
                            style: TextStyles.dmSans(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              height: 1.2,
                              color: ColorTokens.primaryAccent,
                            ),
                          ),
                        ],
                      ),
                      GestureDetector(
                        onTap: _stopSunsetPreview,
                        child: Text(
                          'Stop',
                          style: TextStyles.dmSans(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            height: 1.2,
                            color: ColorTokens.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              CircadianArcCard(
                progress: intensity,
                timeString: timeString,
                glowAnimation: _ambientGlowController,
                phaseTitle: _getPhaseTitle(intensity, isSkipped),
                phaseSubtitle: _getPhaseSubtitle(intensity, isSkipped),
                mindfulPrompt: mindfulPrompt,
              ),
              const SizedBox(height: 16),
              GestureDetector(
                onTap: () => _pickBedtime(context, bedtime),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 16,
                  ),
                  decoration: BoxDecoration(
                    color: ColorTokens.surface,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: ColorTokens.surfaceBorder),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: ColorTokens.primaryAccent.withValues(
                            alpha: 0.15,
                          ),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(
                          Icons.bedtime_outlined,
                          color: ColorTokens.primaryAccent,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Nightly Target',
                              style: TextStyles.dmSans(
                                fontSize: 12,
                                color: ColorTokens.textSecondary,
                                height: 1.3,
                              ),
                            ),
                            Text(
                              timeString,
                              style: TextStyles.fraunces(
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: ColorTokens.surfaceSubtle,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: ColorTokens.surfaceBorder),
                        ),
                        child: Text(
                          bedtime != null ? 'Edit' : 'Set',
                          style: TextStyles.dmSans(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            height: 1.2,
                            color: ColorTokens.primaryAccent,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: SizedBox(
                      height: 54,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: intensity > 0
                              ? ColorTokens.surfaceSubtle
                              : ColorTokens.primaryAccent,
                          foregroundColor: intensity > 0
                              ? ColorTokens.primaryAccent
                              : ColorTokens.background,
                          side: intensity > 0
                              ? const BorderSide(
                                  color: ColorTokens.primaryAccent,
                                  width: 1.2,
                                )
                              : null,
                        ),
                        onPressed: () {
                          if (_isPreviewActive) {
                            _stopSunsetPreview();
                            return;
                          }
                          if (intensity > 0) {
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
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              intensity > 0
                                  ? Icons.pause_circle_outline_rounded
                                  : Icons.wb_twilight_outlined,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              intensity > 0
                                  ? 'Pause Tonight'
                                  : isSkipped
                                  ? 'Resume Sunset'
                                  : 'Start Sunset',
                              style: TextStyles.dmSans(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                height: 1.2,
                                color: intensity > 0
                                    ? ColorTokens.primaryAccent
                                    : ColorTokens.background,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  if (intensity <= 0 && !_isPreviewActive) ...[
                    const SizedBox(width: 10),
                    SizedBox(
                      height: 54,
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: ColorTokens.textPrimary,
                          side: const BorderSide(
                            color: ColorTokens.surfaceBorder,
                            width: 1,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 16),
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
                                fontWeight: FontWeight.w600,
                                height: 1.2,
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
            ],
          ),
        );
    }
  }
}
