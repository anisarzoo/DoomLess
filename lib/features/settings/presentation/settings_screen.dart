import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(24.0),
        children: [
          _buildSectionHeader('About'),
          Card(
            margin: const EdgeInsets.only(bottom: 24),
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              leading: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white12,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.info_outline, color: Colors.white70),
              ),
              title: const Text('About DoomLess', style: TextStyle(fontWeight: FontWeight.bold)),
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
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 8, bottom: 8),
      child: Text(
        title.toUpperCase(),
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          letterSpacing: 1.2,
          color: Colors.white54,
        ),
      ),
    );
  }
}
