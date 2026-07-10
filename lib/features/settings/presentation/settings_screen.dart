import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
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
    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
      ),
      body: RefreshIndicator(
        onRefresh: _checkPermission,
        child: ListView(
          padding: const EdgeInsets.all(24.0),
          children: [
            _buildSectionHeader('System Permissions'),
            Card(
              margin: const EdgeInsets.only(bottom: 24),
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                leading: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: _hasAccessibilityPermission
                        ? const Color(0xFF7EC8A0).withValues(alpha: 0.15)
                        : const Color(0xFFF5A623).withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    _hasAccessibilityPermission ? Icons.verified_user_outlined : Icons.accessibility_new,
                    color: _hasAccessibilityPermission ? const Color(0xFF7EC8A0) : const Color(0xFFF5A623),
                  ),
                ),
                title: const Text(
                  'Sunset Engine Service',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                subtitle: Text(
                  _hasAccessibilityPermission
                      ? 'Active — Screen warmth, dimming, and scroll resistance enabled'
                      : 'Required — Tap to enable Accessibility Service in Android Settings',
                  style: TextStyle(
                    fontSize: 13,
                    color: _hasAccessibilityPermission ? Colors.white70 : const Color(0xFFF5A623),
                  ),
                ),
                trailing: _hasAccessibilityPermission
                    ? const Icon(Icons.check_circle, color: Color(0xFF7EC8A0))
                    : const Icon(Icons.arrow_forward_ios, size: 16, color: Color(0xFFF5A623)),
                onTap: () async {
                  await AccessibilityChannel.openAccessibilitySettings();
                  await Future.delayed(const Duration(seconds: 1));
                  _checkPermission();
                },
              ),
            ),
            _buildSectionHeader('Daily Schedule & Reminders'),
            Card(
              margin: const EdgeInsets.only(bottom: 24),
              child: Column(
                children: [
                  _buildToggle(
                    title: 'Auto-Start Tonight',
                    subtitle: 'Automatically start sunset each night at your target bedtime',
                    icon: Icons.nightlight_round,
                    value: ref.watch(preferencesRepositoryProvider).isAutoSunsetEnabled,
                    onChanged: (val) async {
                      await ref.read(preferencesRepositoryProvider).setAutoSunsetEnabled(val);
                      setState(() {});
                    },
                  ),
                  const Divider(height: 1, indent: 64),
                  _buildToggle(
                    title: 'Bedtime & Sunset Reminders',
                    subtitle: 'Gentle notification 30 minutes before your sunset begins',
                    icon: Icons.notifications_none_rounded,
                    value: ref.watch(preferencesRepositoryProvider).isSunsetReminderEnabled,
                    onChanged: (val) async {
                      await ref.read(preferencesRepositoryProvider).setSunsetReminderEnabled(val);
                      setState(() {});
                    },
                  ),
                ],
              ),
            ),
            _buildSectionHeader('Intervention Modules'),
          Card(
            margin: const EdgeInsets.only(bottom: 24),
            child: Column(
              children: [
                _buildToggle(
                  title: 'Visual Layer',
                  subtitle: 'Dim and warm the screen',
                  icon: Icons.brightness_4,
                  value: ref.watch(preferencesRepositoryProvider).isVisualModuleEnabled,
                  onChanged: (val) async {
                    await ref.read(preferencesRepositoryProvider).setVisualModuleEnabled(val);
                    setState(() {});
                    _syncTogglesToNative();
                  },
                ),
                const Divider(height: 1, indent: 64),
                _buildToggle(
                  title: 'Interaction Layer',
                  subtitle: 'Add resistance to scrolling',
                  icon: Icons.touch_app,
                  value: ref.watch(preferencesRepositoryProvider).isInteractionModuleEnabled,
                  onChanged: (val) async {
                    await ref.read(preferencesRepositoryProvider).setInteractionModuleEnabled(val);
                    setState(() {});
                    _syncTogglesToNative();
                  },
                ),
                const Divider(height: 1, indent: 64),
                _buildToggle(
                  title: 'Audio Layer',
                  subtitle: 'Gradually cap media volume',
                  icon: Icons.volume_down,
                  value: ref.watch(preferencesRepositoryProvider).isAudioModuleEnabled,
                  onChanged: (val) async {
                    await ref.read(preferencesRepositoryProvider).setAudioModuleEnabled(val);
                    setState(() {});
                    _syncTogglesToNative();
                  },
                ),
                const Divider(height: 1, indent: 64),
                _buildToggle(
                  title: 'Haptic Layer',
                  subtitle: 'Subtle heartbeat pulses',
                  icon: Icons.vibration,
                  value: ref.watch(preferencesRepositoryProvider).isHapticModuleEnabled,
                  onChanged: (val) async {
                    await ref.read(preferencesRepositoryProvider).setHapticModuleEnabled(val);
                    setState(() {});
                    _syncTogglesToNative();
                  },
                ),
                const Divider(height: 1, indent: 64),
                _buildToggle(
                  title: 'Cognitive Layer',
                  subtitle: 'Show the sleep companion',
                  icon: Icons.psychology,
                  value: ref.watch(preferencesRepositoryProvider).isCognitiveModuleEnabled,
                  onChanged: (val) async {
                    await ref.read(preferencesRepositoryProvider).setCognitiveModuleEnabled(val);
                    setState(() {});
                    _syncTogglesToNative();
                  },
                ),
              ],
            ),
          ),
          _buildSectionHeader('Sunset Duration'),
          Card(
            margin: const EdgeInsets.only(bottom: 24),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Duration', style: TextStyle(fontWeight: FontWeight.bold)),
                      Text('${ref.watch(preferencesRepositoryProvider).sunsetDurationMinutes} minutes', 
                        style: TextStyle(color: Theme.of(context).colorScheme.primary, fontWeight: FontWeight.bold)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Slider(
                    value: ref.watch(preferencesRepositoryProvider).sunsetDurationMinutes.toDouble().clamp(15.0, 120.0),
                    min: 15,
                    max: 120,
                    divisions: 21,
                    label: '${ref.watch(preferencesRepositoryProvider).sunsetDurationMinutes} min',
                    onChanged: (val) {
                      final newMinutes = val.toInt();
                      final current = ref.read(preferencesRepositoryProvider).sunsetDurationMinutes;
                      if (newMinutes != current) {
                        HapticFeedback.selectionClick();
                        ref.read(preferencesRepositoryProvider).setSunsetDurationMinutes(newMinutes);
                        setState(() {});
                      }
                    },
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Recommended: 45 min. Shorter durations feel faster; longer durations feel like a subconscious natural sunset.',
                    style: TextStyle(fontSize: 12, color: Colors.white70, height: 1.4),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 8, bottom: 8),
      child: Text(
        title.toUpperCase(),
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          letterSpacing: 1.2,
          color: Colors.white54,
        ),
      ),
    );
  }

  Widget _buildToggle({
    required String title,
    required String subtitle,
    required IconData icon,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return SwitchListTile(
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
      subtitle: Text(subtitle, style: const TextStyle(fontSize: 12)),
      secondary: Icon(icon, color: Colors.white70),
      value: value,
      onChanged: (newValue) {
        HapticFeedback.lightImpact();
        onChanged(newValue);
      },
      activeTrackColor: Theme.of(context).colorScheme.primary,
    );
  }

  void _syncTogglesToNative() {
    final prefs = ref.read(preferencesRepositoryProvider);
    // Sync the toggles down to Android so the background service knows
    AccessibilityChannel.syncToggles(
      visual: prefs.isVisualModuleEnabled,
      interaction: prefs.isInteractionModuleEnabled,
      audio: prefs.isAudioModuleEnabled,
      haptic: prefs.isHapticModuleEnabled,
    );
  }
}
