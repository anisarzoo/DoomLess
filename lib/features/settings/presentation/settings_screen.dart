import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:doomless/core/theme/color_tokens.dart';
import 'package:doomless/core/theme/editorial_widgets.dart';
import 'package:doomless/core/theme/text_styles.dart';
import 'package:doomless/features/settings/data/journal_backup.dart';
import 'package:doomless/features/settings/data/preferences_repository.dart';
import 'package:doomless/features/sunset_engine/presentation/sunset_provider.dart';
import 'package:doomless/features/onboarding/presentation/welcome_screen.dart';
import 'package:doomless/features/sleep_companion/data/ambient_sound_service.dart';
import 'package:doomless/core/database/doomless_database.dart';
import 'package:doomless/core/constants/sunset_math.dart';
import 'package:doomless/platform/android/accessibility_channel.dart';
import 'exempt_apps_sheet.dart';

/// Borderless tonal settings view covering reliability, schedule, curves,
/// sensory layers, app exemptions, reading comfort, export, and reset.
class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key, this.bottomPadding = 104});

  final double bottomPadding;

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen>
    with WidgetsBindingObserver {
  bool? _hasAccessibilityPermission;
  bool _hasNotificationPermission = true;
  bool _isBatteryUnrestricted = true;
  OemKeepAliveGuide? _oemGuide;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _checkPermissions();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkPermissions();
    }
  }

  Future<void> _checkPermissions() async {
    final access = await AccessibilityChannel.isAccessibilityEnabled();
    final notify = await AccessibilityChannel.isNotificationPermissionGranted();
    final battery = await AccessibilityChannel.isIgnoringBatteryOptimizations();
    final guide = await AccessibilityChannel.getOemKeepAliveGuide();
    if (mounted) {
      setState(() {
        _hasAccessibilityPermission = access;
        _hasNotificationPermission = notify;
        _isBatteryUnrestricted = battery;
        _oemGuide = guide;
      });
    }
  }

  Future<void> _updateDuration(int minutes) async {
    await ref
        .read(preferencesRepositoryProvider)
        .setSunsetDurationMinutes(minutes);
    ref.read(preferencesRevisionProvider.notifier).bump();
    await ref.read(sunsetEngineProvider.notifier).refreshSchedule();
  }

  Future<void> _pickWeekendBedtime(DateTime? current) async {
    final initial = current ?? DateTime(2026, 1, 1, 0, 0);
    var temp = initial;

    final selected = await showModalBottomSheet<DateTime>(
      context: context,
      backgroundColor: ColorTokens.surface,
      barrierColor: ColorTokens.backgroundDeep.withValues(alpha: 0.72),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      builder: (_) => SafeArea(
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
              const SizedBox(height: 18),
              Text(
                'Weekend Bedtime',
                style: TextStyles.fraunces(
                  fontSize: 22,
                  fontWeight: FontWeight.w400,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Applies to Friday & Saturday nights',
                style: TextStyles.dmSans(
                  fontSize: 12,
                  color: ColorTokens.textTertiary,
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 176,
                child: CupertinoTheme(
                  data: CupertinoThemeData(
                    brightness: Brightness.dark,
                    textTheme: CupertinoTextThemeData(
                      dateTimePickerTextStyle: TextStyles.fraunces(
                        color: ColorTokens.champagne,
                        fontSize: 24,
                        tabular: true,
                      ),
                    ),
                  ),
                  child: CupertinoDatePicker(
                    mode: CupertinoDatePickerMode.time,
                    initialDateTime: initial,
                    onDateTimeChanged: (dt) => temp = dt,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: () => Navigator.of(context).pop(temp),
                  child: const Text('Save Weekend Bedtime'),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    if (selected != null) {
      await ref
          .read(preferencesRepositoryProvider)
          .setWeekendBedtime(selected.hour, selected.minute);
      ref.read(preferencesRevisionProvider.notifier).bump();
      await ref.read(sunsetEngineProvider.notifier).refreshSchedule();
    }
  }

  Future<void> _syncTogglesAndNotify() async {
    final prefs = ref.read(preferencesRepositoryProvider);
    await AccessibilityChannel.syncToggles(
      visual: prefs.isVisualModuleEnabled,
      interaction: prefs.isInteractionModuleEnabled,
      audio: prefs.isAudioModuleEnabled,
      haptic: prefs.isHapticModuleEnabled,
      cognitive: prefs.isCognitiveModuleEnabled,
    );
    ref.read(preferencesRevisionProvider.notifier).bump();
    await ref.read(sunsetEngineProvider.notifier).refreshSchedule();
  }

  Future<void> _pickMorningReminderTime(int hour, int minute) async {
    final initial = DateTime(2026, 1, 1, hour, minute);
    var temp = initial;

    final selected = await showModalBottomSheet<DateTime>(
      context: context,
      backgroundColor: ColorTokens.surface,
      barrierColor: ColorTokens.backgroundDeep.withValues(alpha: 0.72),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      builder: (_) => SafeArea(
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
              const SizedBox(height: 18),
              Text(
                'Morning Check-In',
                style: TextStyles.fraunces(
                  fontSize: 22,
                  fontWeight: FontWeight.w400,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'A gentle prompt to note how rested you feel',
                style: TextStyles.dmSans(
                  fontSize: 12,
                  color: ColorTokens.textTertiary,
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 176,
                child: CupertinoTheme(
                  data: CupertinoThemeData(
                    brightness: Brightness.dark,
                    textTheme: CupertinoTextThemeData(
                      dateTimePickerTextStyle: TextStyles.fraunces(
                        color: ColorTokens.champagne,
                        fontSize: 24,
                        tabular: true,
                      ),
                    ),
                  ),
                  child: CupertinoDatePicker(
                    mode: CupertinoDatePickerMode.time,
                    initialDateTime: initial,
                    onDateTimeChanged: (dt) => temp = dt,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: () => Navigator.of(context).pop(temp),
                  child: const Text('Save Time'),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    if (selected != null) {
      await ref
          .read(preferencesRepositoryProvider)
          .setMorningReminderTime(selected.hour, selected.minute);
      ref.read(preferencesRevisionProvider.notifier).bump();
      await ref.read(sunsetEngineProvider.notifier).refreshSchedule();
    }
  }

  Future<void> _exportJournalJson() async {
    final pretty = await buildJournalBackupJson(
      db: ref.read(doomlessDatabaseProvider),
      prefs: ref.read(preferencesRepositoryProvider),
    );
    await AccessibilityChannel.shareText(
      text: pretty,
      subject: 'DoomLess Sleep Journal Export (JSON)',
    );
  }

  Future<void> _importJournalJson() async {
    final raw = await AccessibilityChannel.pickJsonFile();
    if (raw == null || !mounted) return;

    try {
      final count = await importJournalBackupJson(
        rawJson: raw,
        db: ref.read(doomlessDatabaseProvider),
      );
      ref.read(preferencesRevisionProvider.notifier).bump();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: ColorTokens.surfaceElevated,
          content: Text(
            count == 0
                ? 'No new nights to import — duplicates were skipped.'
                : 'Imported $count night${count == 1 ? '' : 's'} into your journal.',
            style: TextStyles.dmSans(
              fontSize: 13,
              color: ColorTokens.champagne,
            ),
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: ColorTokens.surfaceElevated,
          content: Text(
            'Could not read that JSON file. Please pick a DoomLess export.',
            style: TextStyles.dmSans(fontSize: 13, color: ColorTokens.danger),
          ),
        ),
      );
    }
  }

  Future<void> _confirmAndClearData() async {
    final confirmed = await showDialog<bool>(
      context: context,
      barrierColor: ColorTokens.backgroundDeep.withValues(alpha: 0.72),
      builder: (context) => AlertDialog(
        backgroundColor: ColorTokens.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        title: Text(
          'Clear All Local Data?',
          style: TextStyles.fraunces(fontSize: 22, fontWeight: FontWeight.w400),
        ),
        content: Text(
          'This removes your sleep journal, bedtime target, and preferences from this device. Nothing is stored in the cloud.',
          style: TextStyles.dmSans(
            fontSize: 14,
            color: ColorTokens.textSecondary,
            height: 1.55,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(
              'Keep Data',
              style: TextStyles.dmSans(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: ColorTokens.textSecondary,
              ),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: ColorTokens.danger,
              foregroundColor: ColorTokens.background,
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Clear Everything'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    await ref.read(ambientSoundServiceProvider).stopAll();
    await ref.read(doomlessDatabaseProvider).deleteAllLogs();
    await ref.read(sunsetEngineProvider.notifier).resetAll();
    await ref.read(preferencesRepositoryProvider).clearAll();
    ref.read(preferencesRevisionProvider.notifier).bump();

    if (mounted) {
      Navigator.of(context).pushAndRemoveUntil(
        PageRouteBuilder(
          pageBuilder: (_, _, _) => const WelcomeScreen(),
          transitionsBuilder: (_, animation, _, child) =>
              FadeTransition(opacity: animation, child: child),
        ),
        (_) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final prefsRepo = ref.watch(preferencesRepositoryProvider);
    final duration = prefsRepo.sunsetDurationMinutes;
    final weekendBedtime = prefsRepo.getWeekendBedtime();
    final exemptCount = prefsRepo.exemptPackages.length;
    final softenCount = prefsRepo.softenEarlierPackages.length;
    final morningTime = TimeOfDay(
      hour: prefsRepo.morningReminderHour,
      minute: prefsRepo.morningReminderMinute,
    );
    final warmthTone = prefsRepo.warmthTone;
    final maxDimPct = (prefsRepo.maxDimPercent * 100).round();

    return RefreshIndicator(
      color: ColorTokens.primaryAccent,
      backgroundColor: ColorTokens.surface,
      onRefresh: _checkPermissions,
      child: ListView(
        physics: const BouncingScrollPhysics(),
        padding: EdgeInsets.fromLTRB(24.0, 10.0, 24.0, widget.bottomPadding),
        children: [
          Text(
            'Preferences',
            style: TextStyles.fraunces(
              fontSize: 30,
              fontWeight: FontWeight.w400,
              letterSpacing: -0.6,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Shape how gently your evening winds down.',
            style: TextStyles.dmSans(
              fontSize: 14,
              color: ColorTokens.textSecondary,
            ),
          ),
          const SizedBox(height: 24),

          const EyebrowLabel('System Reliability'),
          TonalSurface(
            margin: const EdgeInsets.only(bottom: 24),
            radius: 22,
            child: Column(
              children: [
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 8,
                  ),
                  leading: Icon(
                    _hasAccessibilityPermission == true
                        ? Icons.verified_user_outlined
                        : Icons.accessibility_new_outlined,
                    color: _hasAccessibilityPermission == true
                        ? ColorTokens.success
                        : ColorTokens.primaryAccent,
                    size: 22,
                  ),
                  title: Text(
                    'Sunset Accessibility Service',
                    style: TextStyles.dmSans(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: ColorTokens.textPrimary,
                    ),
                  ),
                  subtitle: Text(
                    _hasAccessibilityPermission == true
                        ? 'Active • Overlay dimming & scroll friction enabled'
                        : _hasAccessibilityPermission == false
                        ? 'Tap to enable in Android settings'
                        : 'Checking status…',
                    style: TextStyles.dmSans(
                      fontSize: 12,
                      color: _hasAccessibilityPermission == true
                          ? ColorTokens.textTertiary
                          : ColorTokens.primaryAccent,
                    ),
                  ),
                  trailing: Icon(
                    _hasAccessibilityPermission == true
                        ? Icons.check_circle_outline_rounded
                        : Icons.chevron_right_rounded,
                    size: 20,
                    color: _hasAccessibilityPermission == true
                        ? ColorTokens.success
                        : ColorTokens.primaryAccent,
                  ),
                  onTap: () => AccessibilityChannel.openAccessibilitySettings(),
                ),
                const HairlineDivider(indent: 56),
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 8,
                  ),
                  leading: Icon(
                    _isBatteryUnrestricted
                        ? Icons.battery_charging_full_outlined
                        : Icons.battery_saver_outlined,
                    color: _isBatteryUnrestricted
                        ? ColorTokens.success
                        : ColorTokens.primaryAccent,
                    size: 22,
                  ),
                  title: Text(
                    'Background Battery Access',
                    style: TextStyles.dmSans(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: ColorTokens.textPrimary,
                    ),
                  ),
                  subtitle: Text(
                    _isBatteryUnrestricted
                        ? 'Unrestricted • Prevents sudden overlay drops'
                        : 'Set to Unrestricted to prevent flickering drops',
                    style: TextStyles.dmSans(
                      fontSize: 12,
                      color: _isBatteryUnrestricted
                          ? ColorTokens.textTertiary
                          : ColorTokens.primaryAccent,
                    ),
                  ),
                  trailing: Icon(
                    _isBatteryUnrestricted
                        ? Icons.check_circle_outline_rounded
                        : Icons.chevron_right_rounded,
                    size: 20,
                    color: _isBatteryUnrestricted
                        ? ColorTokens.success
                        : ColorTokens.primaryAccent,
                  ),
                  onTap: () => AccessibilityChannel.openBatterySettings(),
                ),
                if (_oemGuide != null && _oemGuide!.steps.isNotEmpty) ...[
                  const HairlineDivider(indent: 56),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Padding(
                          padding: EdgeInsets.only(top: 2),
                          child: Icon(
                            Icons.phonelink_setup_outlined,
                            size: 19,
                            color: ColorTokens.textTertiary,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _oemGuide!.title,
                                style: TextStyles.dmSans(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: ColorTokens.champagne,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                _oemGuide!.steps,
                                style: TextStyles.dmSans(
                                  fontSize: 12,
                                  color: ColorTokens.textTertiary,
                                  height: 1.45,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),

          const EyebrowLabel('Sunset Curve'),
          TonalSurface(
            margin: const EdgeInsets.only(bottom: 24),
            padding: const EdgeInsets.all(20.0),
            radius: 24,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Wind-Down Window',
                      style: TextStyles.dmSans(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: ColorTokens.textPrimary,
                      ),
                    ),
                    Text(
                      '$duration mins',
                      style: TextStyles.fraunces(
                        fontSize: 18,
                        fontWeight: FontWeight.w400,
                        color: ColorTokens.champagne,
                        tabular: true,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [15, 30, 45, 60, 90, 120].map((mins) {
                    final isSelected = duration == mins;
                    return GestureDetector(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        _updateDuration(mins);
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 260),
                        curve: Curves.easeInOutCubic,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? ColorTokens.primaryAccent
                              : ColorTokens.surfaceSubtle,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(
                          '${mins}m',
                          style: TextStyles.dmSans(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            tabular: true,
                            height: 1.1,
                            color: isSelected
                                ? ColorTokens.background
                                : ColorTokens.textSecondary,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),
                Slider(
                  value: duration.toDouble().clamp(
                    SunsetMath.minDurationMinutes.toDouble(),
                    SunsetMath.maxDurationMinutes.toDouble(),
                  ),
                  min: SunsetMath.minDurationMinutes.toDouble(),
                  max: SunsetMath.maxDurationMinutes.toDouble(),
                  divisions: 21,
                  onChanged: (val) {
                    final newMinutes = val.round();
                    if (newMinutes != duration) {
                      HapticFeedback.selectionClick();
                      _updateDuration(newMinutes);
                    }
                  },
                ),
                const SizedBox(height: 8),
                const HairlineDivider(),
                const SizedBox(height: 14),
                const EyebrowLabel(
                  'Curve Personality',
                  padding: EdgeInsets.only(bottom: 10),
                ),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: SunsetCurvePreset.values.map((preset) {
                    final isSelected = prefsRepo.curvePreset == preset;
                    return GestureDetector(
                      onTap: () async {
                        HapticFeedback.selectionClick();
                        await ref
                            .read(preferencesRepositoryProvider)
                            .setCurvePreset(preset);
                        ref.read(preferencesRevisionProvider.notifier).bump();
                        await ref
                            .read(sunsetEngineProvider.notifier)
                            .refreshSchedule();
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 260),
                        curve: Curves.easeInOutCubic,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 13,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? ColorTokens.primaryAccent.withValues(
                                  alpha: 0.16,
                                )
                              : ColorTokens.surfaceSubtle,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(
                          preset.label,
                          style: TextStyles.dmSans(
                            fontSize: 12,
                            fontWeight: isSelected
                                ? FontWeight.w600
                                : FontWeight.w400,
                            color: isSelected
                                ? ColorTokens.champagne
                                : ColorTokens.textSecondary,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 8),
                Text(
                  prefsRepo.curvePreset.subtitle,
                  style: TextStyles.dmSans(
                    fontSize: 12,
                    color: ColorTokens.textTertiary,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  height: 76,
                  width: double.infinity,
                  child: CustomPaint(
                    painter: _SettingsCurvePreviewPainter(
                      durationMinutes: duration,
                      preset: prefsRepo.curvePreset,
                      toneColor: Color.fromARGB(
                        255,
                        warmthTone.red,
                        warmthTone.green,
                        warmthTone.blue,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                const HairlineDivider(),
                const SizedBox(height: 14),
                const EyebrowLabel(
                  'Warmth Tone',
                  padding: EdgeInsets.only(bottom: 10),
                ),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: WarmthTone.values.map((tone) {
                    final isSelected = warmthTone == tone;
                    final swatch = Color.fromARGB(
                      255,
                      tone.red,
                      tone.green,
                      tone.blue,
                    );
                    return GestureDetector(
                      onTap: () async {
                        HapticFeedback.selectionClick();
                        await ref
                            .read(preferencesRepositoryProvider)
                            .setWarmthTone(tone);
                        ref.read(preferencesRevisionProvider.notifier).bump();
                        await ref
                            .read(sunsetEngineProvider.notifier)
                            .refreshSchedule();
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 260),
                        curve: Curves.easeInOutCubic,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 13,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? ColorTokens.primaryAccent.withValues(
                                  alpha: 0.16,
                                )
                              : ColorTokens.surfaceSubtle,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 10,
                              height: 10,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: swatch,
                              ),
                            ),
                            const SizedBox(width: 7),
                            Text(
                              tone.label,
                              style: TextStyles.dmSans(
                                fontSize: 12,
                                fontWeight: isSelected
                                    ? FontWeight.w600
                                    : FontWeight.w400,
                                color: isSelected
                                    ? ColorTokens.champagne
                                    : ColorTokens.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Max Dim Floor',
                      style: TextStyles.dmSans(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: ColorTokens.textPrimary,
                      ),
                    ),
                    Text(
                      '$maxDimPct%',
                      style: TextStyles.dmSans(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: ColorTokens.champagne,
                        tabular: true,
                      ),
                    ),
                  ],
                ),
                Slider(
                  value: prefsRepo.maxDimPercent,
                  min: SunsetMath.minMaxDimPercent,
                  max: SunsetMath.maxMaxDimPercent,
                  divisions: 13,
                  onChanged: (val) async {
                    await ref
                        .read(preferencesRepositoryProvider)
                        .setMaxDimPercent(val);
                    ref.read(preferencesRevisionProvider.notifier).bump();
                  },
                ),
              ],
            ),
          ),

          const EyebrowLabel('Schedule & Reminders'),
          TonalSurface(
            margin: const EdgeInsets.only(bottom: 24),
            radius: 24,
            child: Column(
              children: [
                _buildToggleRow(
                  title: 'Auto-Start Tonight',
                  subtitle: 'Begin wind-down automatically before bedtime',
                  icon: Icons.bedtime_outlined,
                  value: prefsRepo.isAutoSunsetEnabled,
                  onChanged: (val) async {
                    await ref
                        .read(preferencesRepositoryProvider)
                        .setAutoSunsetEnabled(val);
                    ref.read(preferencesRevisionProvider.notifier).bump();
                    await ref
                        .read(sunsetEngineProvider.notifier)
                        .refreshSchedule();
                  },
                ),
                const HairlineDivider(indent: 56),
                _buildToggleRow(
                  title: 'Weekend Bedtime',
                  subtitle: prefsRepo.isWeekendScheduleEnabled
                      ? (weekendBedtime != null
                            ? 'Fri & Sat target: ${TimeOfDay.fromDateTime(weekendBedtime).format(context)}'
                            : 'Tap below to set Friday & Saturday bedtime')
                      : 'Use a gentler target on Friday & Saturday nights',
                  icon: Icons.weekend_outlined,
                  value: prefsRepo.isWeekendScheduleEnabled,
                  onChanged: (val) async {
                    await ref
                        .read(preferencesRepositoryProvider)
                        .setWeekendScheduleEnabled(val);
                    ref.read(preferencesRevisionProvider.notifier).bump();
                    await ref
                        .read(sunsetEngineProvider.notifier)
                        .refreshSchedule();
                    if (val && weekendBedtime == null && mounted) {
                      await _pickWeekendBedtime(null);
                    }
                  },
                ),
                if (prefsRepo.isWeekendScheduleEnabled) ...[
                  const HairlineDivider(indent: 56),
                  ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 4,
                    ),
                    leading: const SizedBox(width: 20),
                    title: Text(
                      weekendBedtime != null
                          ? 'Change weekend time (${TimeOfDay.fromDateTime(weekendBedtime).format(context)})'
                          : 'Set weekend bedtime',
                      style: TextStyles.dmSans(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: ColorTokens.primaryAccent,
                      ),
                    ),
                    trailing: const Icon(
                      Icons.chevron_right_rounded,
                      size: 18,
                      color: ColorTokens.primaryAccent,
                    ),
                    onTap: () => _pickWeekendBedtime(weekendBedtime),
                  ),
                ],
                const HairlineDivider(indent: 56),
                _buildToggleRow(
                  title: 'Bedtime Advance Notice',
                  subtitle: _hasNotificationPermission
                      ? 'Gentle note 30 minutes before sunset begins'
                      : 'Notification permission needed to send reminders',
                  icon: Icons.notifications_outlined,
                  value: prefsRepo.isSunsetReminderEnabled,
                  onChanged: (val) async {
                    if (val) {
                      final granted =
                          await AccessibilityChannel.requestNotificationPermission();
                      if (mounted) {
                        setState(() => _hasNotificationPermission = granted);
                      }
                    }
                    await ref
                        .read(preferencesRepositoryProvider)
                        .setSunsetReminderEnabled(val);
                    ref.read(preferencesRevisionProvider.notifier).bump();
                    await ref
                        .read(sunsetEngineProvider.notifier)
                        .refreshSchedule();
                  },
                ),
                const HairlineDivider(indent: 56),
                _buildToggleRow(
                  title: 'Morning Check-In',
                  subtitle: prefsRepo.isMorningReminderEnabled
                      ? 'Gentle note around ${morningTime.format(context)}'
                      : 'Optional morning prompt to reflect on your rest',
                  icon: Icons.wb_sunny_outlined,
                  value: prefsRepo.isMorningReminderEnabled,
                  onChanged: (val) async {
                    if (val) {
                      final granted =
                          await AccessibilityChannel.requestNotificationPermission();
                      if (mounted) {
                        setState(() => _hasNotificationPermission = granted);
                      }
                    }
                    await ref
                        .read(preferencesRepositoryProvider)
                        .setMorningReminderEnabled(val);
                    ref.read(preferencesRevisionProvider.notifier).bump();
                    await ref
                        .read(sunsetEngineProvider.notifier)
                        .refreshSchedule();
                  },
                ),
                if (prefsRepo.isMorningReminderEnabled) ...[
                  const HairlineDivider(indent: 56),
                  ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 4,
                    ),
                    leading: const SizedBox(width: 20),
                    title: Text(
                      'Check-in time (${morningTime.format(context)})',
                      style: TextStyles.dmSans(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: ColorTokens.primaryAccent,
                      ),
                    ),
                    trailing: const Icon(
                      Icons.chevron_right_rounded,
                      size: 18,
                      color: ColorTokens.primaryAccent,
                    ),
                    onTap: () => _pickMorningReminderTime(
                      prefsRepo.morningReminderHour,
                      prefsRepo.morningReminderMinute,
                    ),
                  ),
                ],
              ],
            ),
          ),

          const EyebrowLabel('Sensory Layers & Exemptions'),
          TonalSurface(
            margin: const EdgeInsets.only(bottom: 24),
            radius: 24,
            child: Column(
              children: [
                _buildToggleRow(
                  title: 'Visual Layer',
                  subtitle: 'Amber warmth and gradual screen dimming',
                  icon: Icons.brightness_4_outlined,
                  value: prefsRepo.isVisualModuleEnabled,
                  onChanged: (val) async {
                    await ref
                        .read(preferencesRepositoryProvider)
                        .setVisualModuleEnabled(val);
                    await _syncTogglesAndNotify();
                  },
                ),
                const HairlineDivider(indent: 56),
                _buildToggleRow(
                  title: 'Interaction Layer',
                  subtitle: 'Calm scroll friction and gentle motion pacing',
                  icon: Icons.touch_app_outlined,
                  value: prefsRepo.isInteractionModuleEnabled,
                  onChanged: (val) async {
                    await ref
                        .read(preferencesRepositoryProvider)
                        .setInteractionModuleEnabled(val);
                    await _syncTogglesAndNotify();
                  },
                ),
                const HairlineDivider(indent: 56),
                _buildToggleRow(
                  title: 'Audio Layer',
                  subtitle: 'Softly lower loud media volume ceilings',
                  icon: Icons.volume_down_outlined,
                  value: prefsRepo.isAudioModuleEnabled,
                  onChanged: (val) async {
                    await ref
                        .read(preferencesRepositoryProvider)
                        .setAudioModuleEnabled(val);
                    await _syncTogglesAndNotify();
                  },
                ),
                const HairlineDivider(indent: 56),
                _buildToggleRow(
                  title: 'Haptic Layer',
                  subtitle: 'Subtle double-pulse rhythm late in wind-down',
                  icon: Icons.vibration_outlined,
                  value: prefsRepo.isHapticModuleEnabled,
                  onChanged: (val) async {
                    await ref
                        .read(preferencesRepositoryProvider)
                        .setHapticModuleEnabled(val);
                    await _syncTogglesAndNotify();
                  },
                ),
                const HairlineDivider(indent: 56),
                _buildToggleRow(
                  title: 'Cognitive Layer',
                  subtitle: 'Mindful prompts and bedtime sleep companion',
                  icon: Icons.psychology_outlined,
                  value: prefsRepo.isCognitiveModuleEnabled,
                  onChanged: (val) async {
                    await ref
                        .read(preferencesRepositoryProvider)
                        .setCognitiveModuleEnabled(val);
                    await _syncTogglesAndNotify();
                  },
                ),
                const HairlineDivider(indent: 56),
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 6,
                  ),
                  leading: const Icon(
                    Icons.apps_outlined,
                    color: ColorTokens.primaryAccent,
                    size: 20,
                  ),
                  title: Text(
                    'Exempt Apps',
                    style: TextStyles.dmSans(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                      color: ColorTokens.textPrimary,
                    ),
                  ),
                  subtitle: Text(
                    exemptCount == 0
                        ? 'Skip dimming for Phone, Camera, Maps, Banking'
                        : '$exemptCount app${exemptCount == 1 ? '' : 's'} exempted',
                    style: TextStyles.dmSans(
                      fontSize: 12,
                      color: ColorTokens.textTertiary,
                    ),
                  ),
                  trailing: const Icon(
                    Icons.chevron_right_rounded,
                    size: 20,
                    color: ColorTokens.textTertiary,
                  ),
                  onTap: () => showExemptAppsSheet(context),
                ),
                const HairlineDivider(indent: 56),
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 6,
                  ),
                  leading: const Icon(
                    Icons.nights_stay_outlined,
                    color: ColorTokens.secondaryAccent,
                    size: 20,
                  ),
                  title: Text(
                    'Soften Earlier Apps',
                    style: TextStyles.dmSans(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                      color: ColorTokens.textPrimary,
                    ),
                  ),
                  subtitle: Text(
                    softenCount == 0
                        ? 'Extra dimming & breath cue for lively evening apps'
                        : '$softenCount app${softenCount == 1 ? '' : 's'} softened earlier',
                    style: TextStyles.dmSans(
                      fontSize: 12,
                      color: ColorTokens.textTertiary,
                    ),
                  ),
                  trailing: const Icon(
                    Icons.chevron_right_rounded,
                    size: 20,
                    color: ColorTokens.textTertiary,
                  ),
                  onTap: () => showSoftenEarlierAppsSheet(context),
                ),
              ],
            ),
          ),

          const EyebrowLabel('Reading Comfort'),
          TonalSurface(
            margin: const EdgeInsets.only(bottom: 24),
            radius: 24,
            child: _buildToggleRow(
              title: 'Larger Night Text',
              subtitle: 'Slightly larger typography for tired eyes',
              icon: Icons.text_fields_rounded,
              value: prefsRepo.isLargeTextEnabled,
              onChanged: (val) async {
                await ref
                    .read(preferencesRepositoryProvider)
                    .setLargeTextEnabled(val);
                ref.read(preferencesRevisionProvider.notifier).bump();
              },
            ),
          ),

          const EyebrowLabel('Data & Privacy'),
          TonalSurface(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(20),
            radius: 24,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.lock_outline_rounded,
                      color: ColorTokens.success,
                      size: 20,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '100% On-Device Privacy',
                            style: TextStyles.dmSans(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: ColorTokens.textPrimary,
                            ),
                          ),
                          Text(
                            'No accounts, no ads, no analytics, no cloud sync.',
                            style: TextStyles.dmSans(
                              fontSize: 12,
                              color: ColorTokens.textTertiary,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: TextButton.icon(
                    style: TextButton.styleFrom(
                      backgroundColor: ColorTokens.surfaceSubtle,
                      foregroundColor: ColorTokens.champagne,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: _exportJournalJson,
                    icon: const Icon(Icons.ios_share_rounded, size: 17),
                    label: Text(
                      'Export Sleep Journal (JSON)',
                      style: TextStyles.dmSans(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        height: 1.1,
                        color: ColorTokens.champagne,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: TextButton.icon(
                    style: TextButton.styleFrom(
                      backgroundColor: ColorTokens.surfaceSubtle,
                      foregroundColor: ColorTokens.textSecondary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: _importJournalJson,
                    icon: const Icon(Icons.file_download_outlined, size: 17),
                    label: Text(
                      'Import Sleep Journal (JSON)',
                      style: TextStyles.dmSans(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        height: 1.1,
                        color: ColorTokens.textSecondary,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: TextButton.icon(
                    style: TextButton.styleFrom(
                      backgroundColor: ColorTokens.danger.withValues(
                        alpha: 0.1,
                      ),
                      foregroundColor: ColorTokens.danger,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: _confirmAndClearData,
                    icon: const Icon(Icons.delete_outline_rounded, size: 17),
                    label: Text(
                      'Clear All Local Data',
                      style: TextStyles.dmSans(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        height: 1.1,
                        color: ColorTokens.danger,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildToggleRow({
    required String title,
    required String subtitle,
    required IconData icon,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      child: Row(
        children: [
          Icon(
            icon,
            color: value ? ColorTokens.primaryAccent : ColorTokens.textTertiary,
            size: 20,
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyles.dmSans(
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                    color: ColorTokens.textPrimary,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyles.dmSans(
                    fontSize: 12,
                    color: ColorTokens.textTertiary,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          QuietSwitch(value: value, onChanged: onChanged),
        ],
      ),
    );
  }
}

class _SettingsCurvePreviewPainter extends CustomPainter {
  _SettingsCurvePreviewPainter({
    required this.durationMinutes,
    required this.preset,
    required this.toneColor,
  });

  final int durationMinutes;
  final SunsetCurvePreset preset;
  final Color toneColor;

  @override
  void paint(Canvas canvas, Size size) {
    const padX = 6.0;
    const padTop = 8.0;
    const padBottom = 14.0;
    final w = size.width - padX * 2;
    final h = size.height - padTop - padBottom;

    // Subtle baseline & midpoint guides
    final guidePaint = Paint()
      ..color = ColorTokens.hairline
      ..strokeWidth = 0.8;
    canvas.drawLine(
      Offset(padX, padTop + h),
      Offset(padX + w, padTop + h),
      guidePaint,
    );
    canvas.drawLine(
      Offset(padX, padTop),
      Offset(padX + w, padTop),
      Paint()
        ..color = ColorTokens.hairline.withValues(alpha: 0.4)
        ..strokeWidth = 0.6,
    );

    final path = Path();
    final fillPath = Path();
    const steps = 48;
    for (int i = 0; i <= steps; i++) {
      final t = i / steps;
      final p = SunsetMath.calculateSigmoidProgress(
        t * durationMinutes,
        durationMinutes,
        preset: preset,
      );
      final x = padX + t * w;
      final y = padTop + (1.0 - p) * h;
      if (i == 0) {
        path.moveTo(x, y);
        fillPath.moveTo(x, padTop + h);
        fillPath.lineTo(x, y);
      } else {
        path.lineTo(x, y);
        fillPath.lineTo(x, y);
      }
    }
    fillPath.lineTo(padX + w, padTop + h);
    fillPath.close();

    canvas.drawPath(
      fillPath,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            toneColor.withValues(alpha: 0.24),
            toneColor.withValues(alpha: 0.02),
          ],
        ).createShader(Rect.fromLTWH(padX, padTop, w, h)),
    );

    canvas.drawPath(
      path,
      Paint()
        ..color = toneColor.withValues(alpha: 0.92)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    // Midpoint indicator dot
    final midX = padX + preset.midpointRatio * w;
    final midP = SunsetMath.calculateSigmoidProgress(
      preset.midpointRatio * durationMinutes,
      durationMinutes,
      preset: preset,
    );
    final midY = padTop + (1.0 - midP) * h;
    canvas.drawCircle(Offset(midX, midY), 3.6, Paint()..color = toneColor);
  }

  @override
  bool shouldRepaint(covariant _SettingsCurvePreviewPainter oldDelegate) {
    return oldDelegate.durationMinutes != durationMinutes ||
        oldDelegate.preset != preset ||
        oldDelegate.toneColor != toneColor;
  }
}
