import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:doomless/features/sunset_engine/presentation/sunset_provider.dart';
import 'package:doomless/features/settings/data/preferences_repository.dart';
import 'package:doomless/features/settings/presentation/settings_screen.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final intensity = ref.watch(sunsetEngineProvider);
    final bedtime = ref.read(preferencesRepositoryProvider).getBedtime();
    final timeString = bedtime != null 
        ? '${bedtime.hour.toString().padLeft(2, '0')}:${bedtime.minute.toString().padLeft(2, '0')}' 
        : 'Not set';

    return Scaffold(
      appBar: AppBar(
        title: const Text('DoomLess'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const SettingsScreen()),
              );
            },
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Spacer(),
            Icon(
              intensity > 0 ? Icons.nights_stay : Icons.wb_sunny_outlined,
              size: 100,
              color: intensity > 0 ? Theme.of(context).colorScheme.primary : Colors.grey,
            ),
            const SizedBox(height: 32),
            Text(
              intensity > 0 ? 'Winding Down...' : 'Daytime',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.displayMedium,
            ),
            const SizedBox(height: 16),
            Text(
              'Sunset Progress: ${(intensity * 100).toInt()}%',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Target Bedtime: $timeString',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Colors.white54,
              ),
            ),
            const Spacer(),
          ],
        ),
      ),
    );
  }
}
