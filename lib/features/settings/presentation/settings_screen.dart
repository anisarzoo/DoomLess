import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:doomless/features/settings/data/preferences_repository.dart';
import 'package:doomless/features/sunset_engine/presentation/sunset_provider.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  @override
  Widget build(BuildContext context) {
    final bedtime = ref.read(preferencesRepositoryProvider).getBedtime();
    final timeString = bedtime != null 
        ? TimeOfDay.fromDateTime(bedtime).format(context)
        : 'Not set';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
      ),
      body: ListView(
        children: [
          ListTile(
            leading: const Icon(Icons.bedtime),
            title: const Text('Target Bedtime'),
            subtitle: Text(timeString),
            trailing: const Icon(Icons.chevron_right),
            onTap: () async {
              final initialTime = bedtime != null 
                  ? TimeOfDay.fromDateTime(bedtime)
                  : const TimeOfDay(hour: 23, minute: 0);
                  
              final newTime = await showTimePicker(
                context: context,
                initialTime: initialTime,
              );
              
              if (newTime != null) {
                await ref.read(preferencesRepositoryProvider).setBedtime(newTime.hour, newTime.minute);
                
                // Invalidate the engine so it immediately recalculates the curve
                ref.invalidate(sunsetEngineProvider);
                
                // Rebuild this screen to show new time
                setState(() {});
              }
            },
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.accessibility_new),
            title: const Text('System Permissions'),
            subtitle: const Text('Enable DoomLess to dim your screen'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              const platform = MethodChannel('com.doomless.app/accessibility');
              platform.invokeMethod('openAccessibilitySettings');
            },
          ),
          ListTile(
            leading: const Icon(Icons.info_outline),
            title: const Text('About DoomLess'),
            subtitle: const Text('The science of gentle disengagement.'),
            onTap: () {
              showAboutDialog(
                context: context,
                applicationName: 'DoomLess',
                applicationVersion: '1.0.0 MVP',
                applicationLegalese: '© 2026 The DoomLess Team',
                children: [
                  const SizedBox(height: 16),
                  const Text(
                    'DoomLess is a digital sleep-readiness app that gradually and scientifically makes the phone boring and unstimulating before bedtime — without hard lockouts or shame-based time restrictions.',
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
