import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:doomless/features/settings/data/preferences_repository.dart';
import 'package:doomless/features/home/presentation/dashboard_screen.dart';

class MorningReflectionScreen extends ConsumerWidget {
  const MorningReflectionScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    const supportiveMessage = "Your wind-down lasted 47 minutes last night — right in your comfort zone. Every night is different, and you made a conscious choice to rest.";

    return Scaffold(
      backgroundColor: const Color(0xFFF0F4F8), // Bright, airy daytime color
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(32.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Spacer(),
              const Icon(Icons.wb_sunny, size: 80, color: Colors.orangeAccent),
              const SizedBox(height: 32),
              Text(
                'Good Morning.',
                style: Theme.of(context).textTheme.displayLarge?.copyWith(
                  color: Colors.black87,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              Text(
                supportiveMessage,
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: Colors.black54,
                  height: 1.5,
                ),
                textAlign: TextAlign.center,
              ),
              const Spacer(),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.black87,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                onPressed: () async {
                  await ref.read(preferencesRepositoryProvider).setLastReflectionDate(DateTime.now());
                  
                  if (context.mounted) {
                    Navigator.of(context).pushReplacement(
                      MaterialPageRoute(builder: (_) => const DashboardScreen()),
                    );
                  }
                },
                child: const Text('Start My Day', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
