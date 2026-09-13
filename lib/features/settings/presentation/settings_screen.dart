import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:doomless/core/theme/color_tokens.dart';
import 'package:doomless/features/settings/data/preferences_repository.dart';
import 'package:doomless/platform/android/accessibility_channel.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _hasAccessibilityPermission = false;

  @override
  void initState() {
    super.initState();
    _checkPermission();
  }

  Future<void> _checkPermission() async {
    final granted = await AccessibilityChannel.isAccessibilityEnabled();
    if (mounted) {
      setState(() => _hasAccessibilityPermission = granted);
    }
  }

  @override
  Widget build(BuildContext context) {
    final prefsRepo = ref.watch(preferencesRepositoryProvider);
    final duration = prefsRepo.sunsetDurationMinutes;

    return Scaffold(
      backgroundColor: ColorTokens.background,
      appBar: AppBar(
        title: Text(
          'Settings',
          style: GoogleFonts.fraunces(
            fontSize: 22,
            fontWeight: FontWeight.w600,
            color: ColorTokens.textPrimary,
          ),
        ),
        leading: Navigator.of(context).canPop()
            ? IconButton(
                icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
                color: ColorTokens.textPrimary,
                onPressed: () => Navigator.of(context).pop(),
              )
            : null,
      ),
      body: RefreshIndicator(
        color: ColorTokens.primaryAccent,
        backgroundColor: ColorTokens.surface,
        onRefresh: _checkPermission,
        child: ListView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 22.0, vertical: 16.0),
          children: [
            // Section 1: System Accessibility Permission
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
                  width: 1,
                ),
              ),
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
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
                        : Icons.accessibility_new_rounded,
                    color: _hasAccessibilityPermission
                        ? ColorTokens.success
                        : ColorTokens.primaryAccent,
                    size: 22,
                  ),
                ),
                title: Text(
                  'Sunset Accessibility Service',
                  style: GoogleFonts.dmSans(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: ColorTokens.textPrimary,
                  ),
                ),
                subtitle: Text(
                  _hasAccessibilityPermission
                      ? 'Active • Screen dimming & scroll friction enabled'
                      : 'Required • Tap to enable in Android settings',
                  style: GoogleFonts.dmSans(
                    fontSize: 12,
                    color: _hasAccessibilityPermission
                        ? ColorTokens.textSecondary
                        : ColorTokens.primaryAccent,
                  ),
                ),
                trailing: Icon(
                  _hasAccessibilityPermission
                      ? Icons.check_circle_rounded
                      : Icons.arrow_forward_ios_rounded,
                  size: 16,
                  color: _hasAccessibilityPermission
                      ? ColorTokens.success
                      : ColorTokens.primaryAccent,
                ),
                onTap: () async {
                  await AccessibilityChannel.openAccessibilitySettings();
                  await Future.delayed(const Duration(seconds: 1));
                  _checkPermission();
                },
              ),
            ),

            // Section 2: Wind-Down Duration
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
                        style: GoogleFonts.dmSans(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: ColorTokens.textPrimary,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                        decoration: BoxDecoration(
                          color: ColorTokens.primaryAccent.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          '$duration mins',
                          style: GoogleFonts.dmSans(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: ColorTokens.primaryAccent,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // Preset Quick Duration Chips
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [30, 45, 60, 90, 120].map((mins) {
                      final isSelected = duration == mins;
                      return GestureDetector(
                        onTap: () {
                          HapticFeedback.selectionClick();
                          ref.read(preferencesRepositoryProvider).setSunsetDurationMinutes(mins);
                          setState(() {});
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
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
                            style: GoogleFonts.dmSans(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: isSelected
                                  ? const Color(0xFF0F0F14)
                                  : ColorTokens.textSecondary,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),

                  const SizedBox(height: 16),

                  Slider(
                    value: duration.toDouble().clamp(30.0, 120.0),
                    min: 30,
                    max: 120,
                    divisions: 18,
                    onChanged: (val) {
                      final newMinutes = val.toInt();
                      if (newMinutes != duration) {
                        HapticFeedback.selectionClick();
                        ref.read(preferencesRepositoryProvider).setSunsetDurationMinutes(newMinutes);
                        setState(() {});
                      }
                    },
                  ),

                  Text(
                    'Default is 90 minutes. A slower, gradual curve feels completely natural and subconscious.',
                    style: GoogleFonts.dmSans(
                      fontSize: 12,
                      color: ColorTokens.textSecondary,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),

            // Section 3: Daily Schedule & Reminders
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
                    subtitle: 'Automatically begin wind-down at scheduled bedtime',
                    icon: Icons.nightlight_round,
                    value: prefsRepo.isAutoSunsetEnabled,
                    onChanged: (val) async {
                      await ref.read(preferencesRepositoryProvider).setAutoSunsetEnabled(val);
                      setState(() {});
                    },
                  ),
                  Divider(height: 1, indent: 64, color: ColorTokens.surfaceBorder),
                  _buildToggleTile(
                    title: 'Bedtime Advance Notice',
                    subtitle: 'Gentle notification 30 minutes before sunset begins',
                    icon: Icons.notifications_none_rounded,
                    value: prefsRepo.isSunsetReminderEnabled,
                    onChanged: (val) async {
                      await ref.read(preferencesRepositoryProvider).setSunsetReminderEnabled(val);
                      setState(() {});
                    },
                  ),
                ],
              ),
            ),

            // Section 4: Multi-Sensory Intervention Modules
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
                      await ref.read(preferencesRepositoryProvider).setVisualModuleEnabled(val);
                      setState(() {});
                      _syncTogglesToNative();
                    },
                  ),
                  Divider(height: 1, indent: 64, color: ColorTokens.surfaceBorder),
                  _buildToggleTile(
                    title: 'Interaction Layer',
                    subtitle: 'Gentle scroll resistance on rapid feed scrolling',
                    icon: Icons.touch_app_outlined,
                    value: prefsRepo.isInteractionModuleEnabled,
                    onChanged: (val) async {
                      await ref.read(preferencesRepositoryProvider).setInteractionModuleEnabled(val);
                      setState(() {});
                      _syncTogglesToNative();
                    },
                  ),
                  Divider(height: 1, indent: 64, color: ColorTokens.surfaceBorder),
                  _buildToggleTile(
                    title: 'Audio Layer',
                    subtitle: 'Gradually cap loud media volumes',
                    icon: Icons.volume_down_outlined,
                    value: prefsRepo.isAudioModuleEnabled,
                    onChanged: (val) async {
                      await ref.read(preferencesRepositoryProvider).setAudioModuleEnabled(val);
                      setState(() {});
                      _syncTogglesToNative();
                    },
                  ),
                  Divider(height: 1, indent: 64, color: ColorTokens.surfaceBorder),
                  _buildToggleTile(
                    title: 'Haptic Layer',
                    subtitle: 'Subtle heartbeat pulses in post-sunset mode',
                    icon: Icons.vibration_outlined,
                    value: prefsRepo.isHapticModuleEnabled,
                    onChanged: (val) async {
                      await ref.read(preferencesRepositoryProvider).setHapticModuleEnabled(val);
                      setState(() {});
                      _syncTogglesToNative();
                    },
                  ),
                  Divider(height: 1, indent: 64, color: ColorTokens.surfaceBorder),
                  _buildToggleTile(
                    title: 'Cognitive Layer',
                    subtitle: 'Present bedside sleep companion upon sunset completion',
                    icon: Icons.psychology_outlined,
                    value: prefsRepo.isCognitiveModuleEnabled,
                    onChanged: (val) async {
                      await ref.read(preferencesRepositoryProvider).setCognitiveModuleEnabled(val);
                      setState(() {});
                      _syncTogglesToNative();
                    },
                  ),
                ],
              ),
            ),

            const SizedBox(height: 60), // padding for floating dock
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 10),
      child: Text(
        title.toUpperCase(),
        style: GoogleFonts.dmSans(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.2,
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
                    fontSize: 12,
                    color: ColorTokens.textSecondary,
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

  void _syncTogglesToNative() {
    final prefs = ref.read(preferencesRepositoryProvider);
    AccessibilityChannel.syncToggles(
      visual: prefs.isVisualModuleEnabled,
      interaction: prefs.isInteractionModuleEnabled,
      audio: prefs.isAudioModuleEnabled,
      haptic: prefs.isHapticModuleEnabled,
    );
  }
}
