import 'dart:async';
import 'dart:ui';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:doomless/features/sunset_engine/presentation/sunset_provider.dart';
import 'package:doomless/features/settings/data/preferences_repository.dart';
import 'package:doomless/features/settings/presentation/settings_screen.dart';
import 'package:doomless/core/theme/color_tokens.dart';
import 'package:doomless/platform/android/accessibility_channel.dart';
import 'package:doomless/features/sleep_companion/presentation/sleep_companion_screen.dart';
import 'views/rhythm_view.dart';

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

  // 30-Second Interactive Sunset Preview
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
    )..repeat(reverse: true);

    _checkPermissions();

    _clockRefreshTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
    });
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

  void _showAccessibilityGuidanceDialog() {
    showModalBottomSheet(
      context: context,
      backgroundColor: ColorTokens.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: ColorTokens.surfaceBorder,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: ColorTokens.primaryAccent.withValues(alpha: 0.15),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.accessibility_new_rounded,
                        color: ColorTokens.primaryAccent,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(
                        'Enable Screen Dimming',
                        style: GoogleFonts.fraunces(
                          fontSize: 22,
                          fontWeight: FontWeight.w600,
                          color: ColorTokens.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  'DoomLess uses Android’s Accessibility Service to gently dim and warm your screen across all apps as bedtime approaches.',
                  style: GoogleFonts.dmSans(
                    fontSize: 14,
                    color: ColorTokens.textSecondary,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: ColorTokens.surfaceSubtle,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: ColorTokens.surfaceBorder),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'How to turn on:',
                        style: GoogleFonts.dmSans(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: ColorTokens.primaryAccent,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '1. Tap "Open Accessibility Settings" below\n2. Look for "Downloaded apps" or "Installed services"\n3. Tap "DoomLess" and switch it ON',
                        style: GoogleFonts.dmSans(
                          fontSize: 13,
                          color: ColorTokens.textPrimary,
                          height: 1.5,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: ColorTokens.primaryAccent,
                      foregroundColor: const Color(0xFF0F0F14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    onPressed: () {
                      Navigator.of(context).pop();
                      AccessibilityChannel.openAccessibilitySettings();
                    },
                    child: Text(
                      'Open Accessibility Settings',
                      style: GoogleFonts.dmSans(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _startSunsetPreview() {
    if (!_hasAccessibilityPermission) {
      _showAccessibilityGuidanceDialog();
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
      setState(() {
        _previewSecondsLeft--;
      });

      if (_previewSecondsLeft <= 0) {
        _stopSunsetPreview();
      } else {
        final simulatedProgress = (30 - _previewSecondsLeft) / 30.0;
        ref.read(sunsetEngineProvider.notifier).setPreviewProgress(simulatedProgress);
      }
    });
  }

  void _stopSunsetPreview() {
    _previewTimer?.cancel();
    _previewTimer = null;
    setState(() {
      _isPreviewActive = false;
      _previewSecondsLeft = 30;
    });
    HapticFeedback.lightImpact();
    ref.read(sunsetEngineProvider.notifier).stopPreview();
  }

  Future<void> _pickBedtime(BuildContext context, DateTime? currentBedtime) async {
    DateTime initialDateTime = currentBedtime ?? DateTime.now();
    DateTime tempTime = initialDateTime;

    await showModalBottomSheet<DateTime>(
      context: context,
      backgroundColor: ColorTokens.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (BuildContext context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 18),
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
                const SizedBox(height: 18),
                Text(
                  'Set Bedtime Target',
                  style: GoogleFonts.fraunces(
                    fontSize: 22,
                    fontWeight: FontWeight.w600,
                    color: ColorTokens.textPrimary,
                  ),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  height: 180,
                  child: CupertinoTheme(
                    data: CupertinoThemeData(
                      brightness: Brightness.dark,
                      textTheme: CupertinoTextThemeData(
                        dateTimePickerTextStyle: GoogleFonts.dmSans(
                          color: ColorTokens.textPrimary,
                          fontSize: 22,
                          fontWeight: FontWeight.w600,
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
    ).then((selectedTime) async {
      if (selectedTime != null) {
        await ref
            .read(preferencesRepositoryProvider)
            .setBedtime(selectedTime.hour, selectedTime.minute);
        ref.invalidate(sunsetEngineProvider);
        if (mounted) setState(() {});
      }
    });
  }

  String _getPhaseTitle(double intensity) {
    if (intensity <= 0.0) return 'Daylight Balance';
    if (intensity < 0.35) return 'Golden Hour';
    if (intensity < 0.75) return 'Twilight Phase';
    if (intensity < 0.99) return 'Nightfall Descent';
    return 'Sleep Readiness';
  }

  String _getPhaseSubtitle(double intensity) {
    if (intensity <= 0.0) return 'Screen crisp & clear • Awaiting tonight’s wind-down';
    if (intensity < 0.35) return 'Gentle amber warmth • Melatonin induction beginning';
    if (intensity < 0.75) return 'Screen softening • Scroll friction subtly engaging';
    if (intensity < 0.99) return 'Deep twilight dim • Phone feels slow & unstimulating';
    return 'Sunset complete • Ready for restful sleep';
  }

  @override
  Widget build(BuildContext context) {
    final intensityState = ref.watch(sunsetEngineProvider);
    final intensity = intensityState.progress;
    final bedtime = ref.read(preferencesRepositoryProvider).getBedtime();
    final timeString = bedtime != null
        ? TimeOfDay.fromDateTime(bedtime).format(context)
        : 'Not set';

    final isCognitiveEnabled =
        ref.watch(preferencesRepositoryProvider).isCognitiveModuleEnabled;
    if (intensity >= 1.0 && isCognitiveEnabled && !_isPreviewActive) {
      return const SleepCompanionScreen();
    }

    final reduceMotion = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (reduceMotion && _ambientGlowController.isAnimating) {
      _ambientGlowController.stop();
    }

    return Scaffold(
      backgroundColor: ColorTokens.background,
      body: Stack(
        children: [
          // Ambient aurora bloom in the background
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
                    (intensity > 0 ? ColorTokens.secondaryAccent : ColorTokens.primaryAccent)
                        .withValues(alpha: intensity > 0 ? 0.12 : 0.07),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),

          SafeArea(
            child: Column(
              children: [
                // Top Header Bar
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 12.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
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
                              Icons.wb_twilight_rounded,
                              size: 20,
                              color: ColorTokens.primaryAccent,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            'DoomLess',
                            style: GoogleFonts.fraunces(
                              fontSize: 22,
                              fontWeight: FontWeight.w700,
                              color: ColorTokens.textPrimary,
                            ),
                          ),
                        ],
                      ),
                      // Sleek Contextual Permission Pill
                      if (!_hasAccessibilityPermission)
                        GestureDetector(
                          onTap: _showAccessibilityGuidanceDialog,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color: ColorTokens.primaryAccent.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: ColorTokens.primaryAccent.withValues(alpha: 0.4),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.warning_amber_rounded,
                                  size: 14,
                                  color: ColorTokens.primaryAccent,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  'Setup Dimming',
                                  style: GoogleFonts.dmSans(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: ColorTokens.primaryAccent,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),

                // Main Tab Body
                Expanded(
                  child: _buildCurrentTab(intensity, timeString, bedtime),
                ),
              ],
            ),
          ),

          // Modern Floating Frosted Glass Dock
          Positioned(
            left: 24,
            right: 24,
            bottom: 20,
            child: _buildFloatingDock(),
          ),
        ],
      ),
    );
  }

  Widget _buildCurrentTab(double intensity, String timeString, DateTime? bedtime) {
    switch (_currentNavIndex) {
      case 1:
        return const RhythmView();
      case 2:
        return const SettingsScreen();
      case 0:
      default:
        return SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 8.0),
          child: Column(
            children: [
              const SizedBox(height: 6),

              // Missing Permission Guidance Banner
              if (!_hasAccessibilityPermission)
                GestureDetector(
                  onTap: _showAccessibilityGuidanceDialog,
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 16),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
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
                          Icons.warning_amber_rounded,
                          color: ColorTokens.primaryAccent,
                          size: 22,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Screen Dimming Not Enabled',
                                style: GoogleFonts.dmSans(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: ColorTokens.textPrimary,
                                ),
                              ),
                              Text(
                                'Tap to enable Accessibility Service for dimming.',
                                style: GoogleFonts.dmSans(
                                  fontSize: 12,
                                  color: ColorTokens.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Icon(
                          Icons.arrow_forward_ios_rounded,
                          size: 14,
                          color: ColorTokens.primaryAccent,
                        ),
                      ],
                    ),
                  ),
                ),

              // 30-Second Preview Active Banner
              if (_isPreviewActive)
                Container(
                  margin: const EdgeInsets.only(bottom: 16),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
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
                            'Previewing Sunset • $_previewSecondsLeft s left',
                            style: GoogleFonts.dmSans(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: ColorTokens.primaryAccent,
                            ),
                          ),
                        ],
                      ),
                      GestureDetector(
                        onTap: _stopSunsetPreview,
                        child: Text(
                          'Stop',
                          style: GoogleFonts.dmSans(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: ColorTokens.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

              // Circadian Twilight Arc Showcase Card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
                decoration: BoxDecoration(
                  color: ColorTokens.surface,
                  borderRadius: BorderRadius.circular(32),
                  border: Border.all(color: ColorTokens.surfaceBorder, width: 1.2),
                  boxShadow: [
                    BoxShadow(
                      color: (intensity > 0 ? ColorTokens.secondaryAccent : ColorTokens.primaryAccent)
                          .withValues(alpha: 0.05),
                      blurRadius: 32,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    // Modern Circular Twilight Arc
                    SizedBox(
                      width: 210,
                      height: 210,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          CustomPaint(
                            size: const Size(210, 210),
                            painter: _CircadianArcPainter(
                              progress: intensity,
                              glow: _ambientGlowController.value,
                            ),
                          ),
                          Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                intensity > 0
                                    ? '${(intensity * 100).toInt()}%'
                                    : timeString,
                                style: GoogleFonts.fraunces(
                                  fontSize: intensity > 0 ? 42 : 28,
                                  fontWeight: FontWeight.w600,
                                  color: ColorTokens.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                intensity > 0 ? 'WIND-DOWN' : 'TARGET BEDTIME',
                                style: GoogleFonts.dmSans(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 1.2,
                                  color: intensity > 0
                                      ? ColorTokens.primaryAccent
                                      : ColorTokens.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Dynamic Phase Pill
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                      decoration: BoxDecoration(
                        color: ColorTokens.surfaceSubtle,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: ColorTokens.surfaceBorder),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: intensity > 0
                                  ? ColorTokens.primaryAccent
                                  : ColorTokens.success,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            _getPhaseTitle(intensity).toUpperCase(),
                            style: GoogleFonts.dmSans(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.0,
                              color: ColorTokens.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 10),

                    Text(
                      _getPhaseSubtitle(intensity),
                      style: GoogleFonts.dmSans(
                        fontSize: 13,
                        color: ColorTokens.textSecondary,
                        height: 1.4,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // Bedtime Target & Schedule Card
              GestureDetector(
                onTap: () => _pickBedtime(context, bedtime),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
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
                          color: ColorTokens.primaryAccent.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(
                          Icons.nightlight_round,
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
                              style: GoogleFonts.dmSans(
                                fontSize: 12,
                                color: ColorTokens.textSecondary,
                              ),
                            ),
                            Text(
                              timeString,
                              style: GoogleFonts.fraunces(
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                                color: ColorTokens.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: ColorTokens.surfaceSubtle,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: ColorTokens.surfaceBorder),
                        ),
                        child: Text(
                          bedtime != null ? 'Edit' : 'Set',
                          style: GoogleFonts.dmSans(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: ColorTokens.primaryAccent,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // Sunset Action Buttons (Manual Trigger + 30s Demo Preview)
              Row(
                children: [
                  // Main Sunset Toggle Button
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
                              : const Color(0xFF0F0F14),
                          side: intensity > 0
                              ? const BorderSide(color: ColorTokens.primaryAccent, width: 1.2)
                              : null,
                        ),
                        onPressed: () {
                          if (_isPreviewActive) {
                            _stopSunsetPreview();
                            return;
                          }
                          if (intensity > 0) {
                            ref.read(sunsetEngineProvider.notifier).stopManualSunset();
                          } else {
                            if (!_hasAccessibilityPermission) {
                              _showAccessibilityGuidanceDialog();
                              return;
                            }
                            ref.read(sunsetEngineProvider.notifier).startManualSunset();
                          }
                        },
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              intensity > 0 ? Icons.stop_rounded : Icons.wb_twilight_rounded,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              intensity > 0 ? 'Stop Wind-Down' : 'Start Sunset',
                              style: GoogleFonts.dmSans(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(width: 10),

                  // 30s Quick Preview Button
                  if (intensity <= 0 && !_isPreviewActive)
                    SizedBox(
                      height: 54,
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: ColorTokens.textPrimary,
                          side: const BorderSide(color: ColorTokens.surfaceBorder, width: 1),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                        ),
                        onPressed: _startSunsetPreview,
                        child: Row(
                          children: [
                            const Icon(Icons.play_arrow_rounded, size: 18, color: ColorTokens.primaryAccent),
                            const SizedBox(width: 4),
                            Text(
                              '30s Demo',
                              style: GoogleFonts.dmSans(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),

              const SizedBox(height: 84), // Extra room for floating dock
            ],
          ),
        );
    }
  }

  Widget _buildFloatingDock() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(28),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          decoration: BoxDecoration(
            color: const Color(0xE6141422), // 90% opacity deep surface
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: ColorTokens.surfaceBorder, width: 1.2),
            boxShadow: [
              BoxShadow(
                color: ColorTokens.background.withValues(alpha: 0.6),
                blurRadius: 24,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildDockItem(0, Icons.bedtime_outlined, Icons.bedtime_rounded, 'Tonight'),
              _buildDockItem(1, Icons.auto_graph_outlined, Icons.auto_graph_rounded, 'Rhythm'),
              _buildDockItem(2, Icons.tune_outlined, Icons.tune_rounded, 'Settings'),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDockItem(int index, IconData outlineIcon, IconData filledIcon, String label) {
    final isSelected = _currentNavIndex == index;
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        setState(() => _currentNavIndex = index);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeInOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected
              ? ColorTokens.primaryAccent.withValues(alpha: 0.15)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isSelected ? filledIcon : outlineIcon,
              size: 20,
              color: isSelected ? ColorTokens.primaryAccent : ColorTokens.textSecondary,
            ),
            if (isSelected) ...[
              const SizedBox(width: 8),
              Text(
                label,
                style: GoogleFonts.dmSans(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: ColorTokens.primaryAccent,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _CircadianArcPainter extends CustomPainter {
  final double progress;
  final double glow;

  _CircadianArcPainter({required this.progress, required this.glow});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width / 2) - 14;

    // Track Paint (Subtle background circle)
    final trackPaint = Paint()
      ..color = ColorTokens.surfaceBorder
      ..style = PaintingStyle.stroke
      ..strokeWidth = 10.0
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, trackPaint);

    // Active Sweep Arc
    final activeSweep = progress > 0 ? (progress * 2 * 3.141592653589793) : (0.15 * 2 * 3.141592653589793);
    final startAngle = -3.141592653589793 / 2; // top center

    // Glow aura behind arc
    final auraPaint = Paint()
      ..color = (progress > 0 ? ColorTokens.secondaryAccent : ColorTokens.primaryAccent)
          .withValues(alpha: 0.15 + (glow * 0.1))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 18.0
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10);

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      startAngle,
      activeSweep,
      false,
      auraPaint,
    );

    // Active Gradient Arc
    final activePaint = Paint()
      ..shader = SweepGradient(
        startAngle: 0.0,
        endAngle: 3.141592653589793 * 2,
        colors: [
          ColorTokens.primaryAccent,
          ColorTokens.secondaryAccent,
          ColorTokens.twilightPurple,
          ColorTokens.primaryAccent,
        ],
        transform: GradientRotation(startAngle),
      ).createShader(Rect.fromCircle(center: center, radius: radius))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 10.0
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      startAngle,
      activeSweep,
      false,
      activePaint,
    );
  }

  @override
  bool shouldRepaint(covariant _CircadianArcPainter oldDelegate) {
    return oldDelegate.progress != progress || oldDelegate.glow != glow;
  }
}
