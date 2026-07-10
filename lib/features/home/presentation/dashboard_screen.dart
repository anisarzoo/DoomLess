import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:doomless/features/sunset_engine/presentation/sunset_provider.dart';
import 'package:doomless/features/settings/data/preferences_repository.dart';
import 'package:doomless/features/settings/presentation/settings_screen.dart';
import 'package:doomless/core/theme/color_tokens.dart';
import 'package:doomless/platform/android/accessibility_channel.dart';
import 'package:doomless/features/sleep_companion/presentation/sleep_companion_screen.dart';
import 'views/stats_view.dart';
import 'views/history_view.dart';
import 'views/insights_view.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _glowController;
  bool _hasAccessibilityPermission = true;
  Timer? _timer;
  int _currentNavIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _glowController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat(reverse: true);

    _checkPermissions();

    _timer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _glowController.dispose();
    _timer?.cancel();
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

  Future<bool?> _showPermissionPrompt(BuildContext context) {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1A1D2D),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(color: ColorTokens.primaryAccent.withValues(alpha: 0.4)),
        ),
        title: Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: ColorTokens.primaryAccent, size: 26),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Permission Required',
                style: GoogleFonts.fraunces(
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                  color: ColorTokens.textPrimary,
                ),
              ),
            ),
          ],
        ),
        content: Text(
          'To smoothly dim your screen and apply warm sunset colors across your phone, DoomLess needs its Accessibility Service enabled.',
          style: GoogleFonts.dmSans(
            fontSize: 14,
            color: ColorTokens.textSecondary,
            height: 1.5,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx, true);
            },
            child: Text(
              'Start Without Dimming',
              style: GoogleFonts.dmSans(
                color: ColorTokens.textSecondary.withValues(alpha: 0.7),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: ColorTokens.primaryAccent,
              foregroundColor: const Color(0xFF0F0F14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
            onPressed: () {
              Navigator.pop(ctx, false);
              _showAccessibilityGuideSheet(context);
            },
            child: Text(
              'Enable in Settings',
              style: GoogleFonts.dmSans(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }

  void _showAccessibilityGuideSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF151828),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: ColorTokens.primaryAccent.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(Icons.accessibility_new, color: ColorTokens.primaryAccent),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      'Enable Sunset Engine',
                      style: GoogleFonts.fraunces(
                        fontSize: 22,
                        fontWeight: FontWeight.w600,
                        color: ColorTokens.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                'Android places third-party services inside a sub-menu. Here’s how to find it in 3 quick steps:',
                style: GoogleFonts.dmSans(
                  fontSize: 14,
                  color: ColorTokens.textSecondary.withValues(alpha: 0.85),
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 20),
              _buildGuideStep(
                number: '1',
                title: 'Look for "Downloaded apps" or "Installed apps"',
                subtitle: 'On some devices, scroll down to find "DoomLess" directly.',
              ),
              const SizedBox(height: 14),
              _buildGuideStep(
                number: '2',
                title: 'Select "DoomLess"',
                subtitle: 'Tap our service name inside the list.',
              ),
              const SizedBox(height: 14),
              _buildGuideStep(
                number: '3',
                title: 'Turn ON "Use DoomLess"',
                subtitle: 'Toggle the switch and tap Allow to grant screen dimming.',
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: ColorTokens.primaryAccent,
                    foregroundColor: const Color(0xFF0F0F14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  onPressed: () {
                    Navigator.pop(ctx);
                    AccessibilityChannel.openAccessibilitySettings();
                  },
                  child: Text(
                    'Got It — Open Accessibility Settings',
                    style: GoogleFonts.dmSans(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildGuideStep({required String number, required String title, required String subtitle}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 28,
          height: 28,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: ColorTokens.primaryAccent.withValues(alpha: 0.2),
            shape: BoxShape.circle,
          ),
          child: Text(
            number,
            style: GoogleFonts.dmSans(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: ColorTokens.primaryAccent,
            ),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: GoogleFonts.dmSans(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: ColorTokens.textPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: GoogleFonts.dmSans(
                  fontSize: 13,
                  color: ColorTokens.textSecondary.withValues(alpha: 0.8),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _pickBedtime(BuildContext context, DateTime? currentBedtime) async {
    DateTime initialDateTime = currentBedtime ?? DateTime.now();
    DateTime tempTime = initialDateTime;

    await showModalBottomSheet<DateTime>(
      context: context,
      backgroundColor: const Color(0xFF151828),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (BuildContext context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  'Target Bedtime',
                  style: GoogleFonts.fraunces(
                    fontSize: 22,
                    fontWeight: FontWeight.w600,
                    color: ColorTokens.textPrimary,
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 200,
                  child: CupertinoTheme(
                    data: CupertinoThemeData(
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
                  height: 54,
                  child: ElevatedButton(
                    onPressed: () => Navigator.of(context).pop(tempTime),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: ColorTokens.primaryAccent,
                      foregroundColor: const Color(0xFF0F0F14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                      ),
                    ),
                    child: Text(
                      'Save Bedtime',
                      style: GoogleFonts.dmSans(
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                      ),
                    ),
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
    if (intensity >= 1.0 && isCognitiveEnabled) {
      return const SleepCompanionScreen();
    }

    return Scaffold(
      backgroundColor: const Color(0xFF0D0F18),
      body: SafeArea(
        child: Column(
          children: [
            // Header Bar
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 12.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const SizedBox(width: 40), // spacer for centering
                  Text(
                    'DoomLess',
                    style: GoogleFonts.fraunces(
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      color: ColorTokens.textPrimary,
                    ),
                  ),
                  InkWell(
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const SettingsScreen(),
                        ),
                      );
                    },
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.08),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.settings, color: Colors.white, size: 20),
                    ),
                  ),
                ],
              ),
            ),

            // Permission Warning Card
            if (!_hasAccessibilityPermission)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                child: InkWell(
                  onTap: () {
                    _showAccessibilityGuideSheet(context);
                  },
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1E1A22),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: ColorTokens.primaryAccent.withValues(alpha: 0.45),
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: ColorTokens.primaryAccent.withValues(alpha: 0.15),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.warning_amber_rounded,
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
                                'System Permission Missing',
                                style: GoogleFonts.dmSans(
                                  fontWeight: FontWeight.w700,
                                  color: ColorTokens.primaryAccent,
                                  fontSize: 14,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'DoomLess cannot dim your screen.\nTap to fix.',
                                style: GoogleFonts.dmSans(
                                  fontSize: 12,
                                  color: ColorTokens.textSecondary.withValues(alpha: 0.8),
                                  height: 1.3,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          Icons.chevron_right,
                          color: ColorTokens.primaryAccent,
                          size: 24,
                        ),
                      ],
                    ),
                  ),
                ),
              ),

            Expanded(
              child: _buildCurrentTabContent(intensity, timeString, bedtime),
            ),
          ],
        ),
      ),

      // Sleek 4-item Bottom Navigation Bar
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: const Color(0xFF0D0F18),
          border: Border(
            top: BorderSide(
              color: Colors.white.withValues(alpha: 0.06),
              width: 1,
            ),
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildNavItem(0, Icons.home_rounded, 'Home'),
                _buildNavItem(1, Icons.bar_chart_rounded, 'Stats'),
                _buildNavItem(2, Icons.history_rounded, 'History'),
                _buildNavItem(3, Icons.lightbulb_outline_rounded, 'Insights'),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCurrentTabContent(double intensity, String timeString, DateTime? bedtime) {
    switch (_currentNavIndex) {
      case 1:
        return const StatsView();
      case 2:
        return const HistoryView();
      case 3:
        return const InsightsView();
      case 0:
      default:
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Spacer(),
              // Glowing Sun / Sunset Radial Dial Piece
              AnimatedBuilder(
                animation: _glowController,
                builder: (context, child) {
                  return CustomPaint(
                    painter: _SunsetRadialPainter(
                      glowProgress: _glowController.value,
                      intensity: intensity,
                    ),
                    child: SizedBox(
                      width: 220,
                      height: 220,
                      child: Center(
                        child: Container(
                          width: 156,
                          height: 156,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: const Color(0xFF151828),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.08),
                              width: 1.5,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: ColorTokens.primaryAccent
                                    .withValues(alpha: 0.1 + (_glowController.value * 0.12)),
                                blurRadius: 36,
                                spreadRadius: 4,
                              ),
                            ],
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                intensity > 0
                                    ? Icons.wb_twilight_rounded
                                    : Icons.wb_sunny_rounded,
                                size: 52,
                                color: ColorTokens.primaryAccent,
                              ),
                              const SizedBox(height: 8),
                              Container(
                                width: 44,
                                height: 3,
                                decoration: BoxDecoration(
                                  color: ColorTokens.primaryAccent.withValues(alpha: 0.6),
                                  borderRadius: BorderRadius.circular(2),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 28),
              // Daytime Active / Sunset Active Text
              Text(
                intensity > 0 ? 'Sunset Active' : 'Daytime Active',
                style: GoogleFonts.fraunces(
                  fontSize: 28,
                  fontWeight: FontWeight.w600,
                  color: ColorTokens.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                intensity > 0
                    ? 'Wind-down progress: ${(intensity * 100).toInt()}%'
                    : _buildIdleSubtitle(bedtime),
                style: GoogleFonts.dmSans(
                  fontSize: 15,
                  color: ColorTokens.textSecondary.withValues(alpha: 0.75),
                ),
              ),
              const Spacer(),

              // Primary Sunset Action Button
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: intensity > 0
                        ? const Color(0xFF1E1A22)
                        : ColorTokens.primaryAccent,
                    foregroundColor: intensity > 0
                        ? ColorTokens.primaryAccent
                        : const Color(0xFF0F0F14),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                      side: intensity > 0
                          ? BorderSide(color: ColorTokens.primaryAccent.withValues(alpha: 0.4))
                          : BorderSide.none,
                    ),
                  ),
                  onPressed: () async {
                    if (intensity > 0) {
                      ref.read(sunsetEngineProvider.notifier).stopManualSunset();
                    } else {
                      if (!_hasAccessibilityPermission) {
                        final proceed = await _showPermissionPrompt(context);
                        if (proceed != true) return;
                      }
                      ref.read(sunsetEngineProvider.notifier).startManualSunset();
                    }
                  },
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        intensity > 0 ? Icons.stop_rounded : Icons.wb_sunny_outlined,
                        size: 22,
                      ),
                      const SizedBox(width: 10),
                      Text(
                        intensity > 0 ? 'Stop Wind-Down' : 'Start Sunset Now',
                        style: GoogleFonts.dmSans(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // Target Bedtime Pill Card
              InkWell(
                onTap: () => _pickBedtime(context, bedtime),
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                  decoration: BoxDecoration(
                    color: const Color(0xFF151828),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.08),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.nightlight_round,
                          color: ColorTokens.primaryAccent, size: 20),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Target Bedtime: $timeString',
                          style: GoogleFonts.dmSans(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: ColorTokens.textPrimary,
                          ),
                        ),
                      ),
                      Icon(Icons.edit_outlined,
                          color: ColorTokens.textSecondary.withValues(alpha: 0.6),
                          size: 18),
                    ],
                  ),
                ),
              ),
              const Spacer(),
            ],
          ),
        );
    }
  }

  String _buildIdleSubtitle(DateTime? bedtime) {
    if (bedtime == null) return 'No bedtime set — tap below to schedule';
    final now = DateTime.now();
    final diff = bedtime.difference(now);
    if (diff.isNegative) {
      return 'Sunset scheduled for bedtime';
    }
    final hours = diff.inHours;
    final minutes = diff.inMinutes % 60;
    if (hours > 0) {
      return 'Sunset auto-starts in ${hours}h ${minutes}m';
    } else {
      return 'Sunset auto-starts in ${minutes}m';
    }
  }

  Widget _buildNavItem(int index, IconData icon, String label) {
    final isSelected = _currentNavIndex == index;
    final color = isSelected
        ? ColorTokens.primaryAccent
        : ColorTokens.textSecondary.withValues(alpha: 0.45);

    return InkWell(
      onTap: () {
        setState(() => _currentNavIndex = index);
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(height: 4),
            Text(
              label,
              style: GoogleFonts.dmSans(
                fontSize: 11,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SunsetRadialPainter extends CustomPainter {
  final double glowProgress;
  final double intensity;

  _SunsetRadialPainter({required this.glowProgress, required this.intensity});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 14;

    final rayPaint = Paint()
      ..color = ColorTokens.primaryAccent.withValues(alpha: 0.25 + (glowProgress * 0.15))
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;

    final inactiveRayPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.08)
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;

    const int rayCount = 12;
    for (int i = 0; i < rayCount; i++) {
      final angle = (i * 2 * math.pi / rayCount) - (math.pi / 2);
      final isTopHalf = i <= 3 || i >= 9;
      final paintToUse = (isTopHalf || intensity > 0) ? rayPaint : inactiveRayPaint;

      final start = Offset(
        center.dx + math.cos(angle) * (radius - 8),
        center.dy + math.sin(angle) * (radius - 8),
      );
      final end = Offset(
        center.dx + math.cos(angle) * radius,
        center.dy + math.sin(angle) * radius,
      );
      canvas.drawLine(start, end, paintToUse);
    }
  }

  @override
  bool shouldRepaint(covariant _SunsetRadialPainter oldDelegate) {
    return oldDelegate.glowProgress != glowProgress ||
        oldDelegate.intensity != intensity;
  }
}
