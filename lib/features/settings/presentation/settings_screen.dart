import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:doomless/core/theme/color_tokens.dart';
import 'package:doomless/core/theme/text_styles.dart';
import 'package:doomless/features/settings/data/preferences_repository.dart';
import 'package:doomless/features/sunset_engine/presentation/sunset_provider.dart';
import 'package:doomless/features/onboarding/presentation/welcome_screen.dart';
import 'package:doomless/features/sleep_companion/data/ambient_sound_service.dart';
import 'package:doomless/core/database/doomless_database.dart';
import 'package:doomless/core/constants/sunset_math.dart';
import 'package:doomless/platform/android/accessibility_channel.dart';

/// Full user settings panel covering system permissions, duration window,
/// schedule & reminders, sensory layer toggles, and on-device data controls.
class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key, this.bottomPadding = 96});

  final double bottomPadding;

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen>
    with WidgetsBindingObserver {
  bool _hasAccessibilityPermission = false;
  bool _hasNotificationPermission = true;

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
    if (mounted) {
      setState(() {
        _hasAccessibilityPermission = access;
        _hasNotificationPermission = notify;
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

  Future<void> _confirmAndClearData() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: ColorTokens.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: const BorderSide(color: ColorTokens.surfaceBorder),
        ),
        title: Text(
          'Clear All Local Data?',
          style: TextStyles.fraunces(fontSize: 22, fontWeight: FontWeight.w600),
        ),
        content: Text(
          'This removes your sleep journal, bedtime target, and preferences from this device. Nothing is stored in the cloud.',
          style: TextStyles.dmSans(
            fontSize: 15,
            color: ColorTokens.textSecondary,
            height: 1.5,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(
              'Keep Data',
              style: TextStyles.dmSans(
                fontSize: 14,
                fontWeight: FontWeight.w600,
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

    await ref.read(ambientSoundServiceProvider).stop();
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

    return RefreshIndicator(
      color: ColorTokens.primaryAccent,
      backgroundColor: ColorTokens.surface,
      onRefresh: _checkPermissions,
      child: ListView(
        physics: const BouncingScrollPhysics(),
        padding: EdgeInsets.fromLTRB(24.0, 8.0, 24.0, widget.bottomPadding),
        children: [
          _buildSectionHeader('System Permission'),
          Container(
            margin: const EdgeInsets.only(bottom: 24),
            decoration: BoxDecoration(
              color: ColorTokens.surface,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: _hasAccessibilityPermission
                    ? ColorTokens.surfaceBorder
                    : ColorTokens.primaryAccent.withValues(alpha: 0.4),
              ),
            ),
            child: Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(22),
              clipBehavior: Clip.antiAlias,
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 8,
                ),
                leading: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: _hasAccessibilityPermission
                        ? ColorTokens.success.withValues(alpha: 0.15)
                        : ColorTokens.primaryAccent.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    _hasAccessibilityPermission
                        ? Icons.verified_user_outlined
                        : Icons.accessibility_new_outlined,
                    color: _hasAccessibilityPermission
                        ? ColorTokens.success
                        : ColorTokens.primaryAccent,
                    size: 22,
                  ),
                ),
                title: Text(
                  'Sunset Accessibility Service',
                  style: TextStyles.dmSans(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    height: 1.3,
                    color: ColorTokens.textPrimary,
                  ),
                ),
                subtitle: Text(
                  _hasAccessibilityPermission
                      ? 'Active • Overlay dimming & scroll friction enabled'
                      : 'Tap to enable in Android settings',
                  style: TextStyles.dmSans(
                    fontSize: 12,
                    height: 1.4,
                    color: _hasAccessibilityPermission
                        ? ColorTokens.textSecondary
                        : ColorTokens.primaryAccent,
                  ),
                ),
                trailing: Icon(
                  _hasAccessibilityPermission
                      ? Icons.check_circle_outline_rounded
                      : Icons.chevron_right_rounded,
                  size: 20,
                  color: _hasAccessibilityPermission
                      ? ColorTokens.success
                      : ColorTokens.primaryAccent,
                ),
                onTap: () => AccessibilityChannel.openAccessibilitySettings(),
              ),
            ),
          ),

          _buildSectionHeader('Sunset Duration'),
          Container(
            margin: const EdgeInsets.only(bottom: 24),
            padding: const EdgeInsets.all(20.0),
            decoration: BoxDecoration(
              color: ColorTokens.surface,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: ColorTokens.surfaceBorder),
            ),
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
                        fontWeight: FontWeight.w700,
                        height: 1.3,
                        color: ColorTokens.textPrimary,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: ColorTokens.primaryAccent.withValues(
                          alpha: 0.15,
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        '$duration mins',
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
                const SizedBox(height: 16),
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
                        duration: const Duration(milliseconds: 300),
                        curve: Curves.easeInOutCubic,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? ColorTokens.primaryAccent
                              : ColorTokens.surfaceSubtle,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isSelected
                                ? ColorTokens.primaryAccent
                                : ColorTokens.surfaceBorder,
                          ),
                        ),
                        child: Text(
                          '${mins}m',
                          style: TextStyles.dmSans(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            height: 1.2,
                            color: isSelected
                                ? ColorTokens.background
                                : ColorTokens.textSecondary,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),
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
                Text(
                  'Default is ${SunsetMath.defaultDurationMinutes} minutes. Adjust between 15 and 120 minutes to match how quickly you like to wind down.',
                  style: TextStyles.dmSans(
                    fontSize: 13,
                    color: ColorTokens.textSecondary,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),

          _buildSectionHeader('Schedule & Reminders'),
          Container(
            margin: const EdgeInsets.only(bottom: 24),
            decoration: BoxDecoration(
              color: ColorTokens.surface,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: ColorTokens.surfaceBorder),
            ),
            child: Column(
              children: [
                _buildToggleTile(
                  title: 'Auto-Start Tonight',
                  subtitle:
                      'Automatically begin wind-down at your scheduled bedtime',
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
                const Divider(
                  height: 1,
                  indent: 64,
                  color: ColorTokens.surfaceBorder,
                ),
                _buildToggleTile(
                  title: 'Bedtime Advance Notice',
                  subtitle: _hasNotificationPermission
                      ? 'Gentle notification 30 minutes before sunset begins'
                      : 'Notification permission needed to send gentle notice',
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
              ],
            ),
          ),

          _buildSectionHeader('Sunset Modules'),
          Container(
            margin: const EdgeInsets.only(bottom: 24),
            decoration: BoxDecoration(
              color: ColorTokens.surface,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: ColorTokens.surfaceBorder),
            ),
            child: Column(
              children: [
                _buildToggleTile(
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
                const Divider(
                  height: 1,
                  indent: 64,
                  color: ColorTokens.surfaceBorder,
                ),
                _buildToggleTile(
                  title: 'Interaction Layer',
                  subtitle:
                      'Calm scroll friction and gentle in-app animation pacing',
                  icon: Icons.touch_app_outlined,
                  value: prefsRepo.isInteractionModuleEnabled,
                  onChanged: (val) async {
                    await ref
                        .read(preferencesRepositoryProvider)
                        .setInteractionModuleEnabled(val);
                    await _syncTogglesAndNotify();
                  },
                ),
                const Divider(
                  height: 1,
                  indent: 64,
                  color: ColorTokens.surfaceBorder,
                ),
                _buildToggleTile(
                  title: 'Audio Layer',
                  subtitle: 'Gradually cap loud media volumes',
                  icon: Icons.volume_down_outlined,
                  value: prefsRepo.isAudioModuleEnabled,
                  onChanged: (val) async {
                    await ref
                        .read(preferencesRepositoryProvider)
                        .setAudioModuleEnabled(val);
                    await _syncTogglesAndNotify();
                  },
                ),
                const Divider(
                  height: 1,
                  indent: 64,
                  color: ColorTokens.surfaceBorder,
                ),
                _buildToggleTile(
                  title: 'Haptic Layer',
                  subtitle: 'Subtle double-pulse rhythm during late wind-down',
                  icon: Icons.vibration_outlined,
                  value: prefsRepo.isHapticModuleEnabled,
                  onChanged: (val) async {
                    await ref
                        .read(preferencesRepositoryProvider)
                        .setHapticModuleEnabled(val);
                    await _syncTogglesAndNotify();
                  },
                ),
                const Divider(
                  height: 1,
                  indent: 64,
                  color: ColorTokens.surfaceBorder,
                ),
                _buildToggleTile(
                  title: 'Cognitive Layer',
                  subtitle:
                      'Mindful prompts and bedside sleep companion at bedtime',
                  icon: Icons.psychology_outlined,
                  value: prefsRepo.isCognitiveModuleEnabled,
                  onChanged: (val) async {
                    await ref
                        .read(preferencesRepositoryProvider)
                        .setCognitiveModuleEnabled(val);
                    await _syncTogglesAndNotify();
                  },
                ),
              ],
            ),
          ),

          _buildSectionHeader('Data & Privacy'),
          Container(
            margin: const EdgeInsets.only(bottom: 16),
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: ColorTokens.surface,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: ColorTokens.surfaceBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: ColorTokens.success.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.lock_outline_rounded,
                        color: ColorTokens.success,
                        size: 20,
                      ),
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
                              fontWeight: FontWeight.w700,
                              height: 1.3,
                              color: ColorTokens.textPrimary,
                            ),
                          ),
                          Text(
                            'No accounts, no ads, no analytics, and no cloud sync.',
                            style: TextStyles.dmSans(
                              fontSize: 12,
                              color: ColorTokens.textSecondary,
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
                  height: 48,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: ColorTokens.danger,
                      side: BorderSide(
                        color: ColorTokens.danger.withValues(alpha: 0.5),
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    onPressed: _confirmAndClearData,
                    icon: const Icon(Icons.delete_outline_rounded, size: 18),
                    label: Text(
                      'Clear All Local Data',
                      style: TextStyles.dmSans(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        height: 1.2,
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

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 10),
      child: Text(
        title.toUpperCase(),
        style: TextStyles.dmSans(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.2,
          height: 1.2,
          color: ColorTokens.textTertiary,
        ),
      ),
    );
  }

  Widget _buildToggleTile({
    required String title,
    required String subtitle,
    required IconData icon,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: ColorTokens.surfaceSubtle,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: ColorTokens.primaryAccent, size: 20),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyles.dmSans(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    height: 1.3,
                    color: ColorTokens.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyles.dmSans(
                    fontSize: 12,
                    color: ColorTokens.textSecondary,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          Switch.adaptive(
            value: value,
            activeTrackColor: ColorTokens.primaryAccent,
            onChanged: (newVal) {
              HapticFeedback.lightImpact();
              onChanged(newVal);
            },
          ),
        ],
      ),
    );
  }
}
