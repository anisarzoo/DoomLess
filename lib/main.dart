import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:doomless/core/theme/app_theme.dart';
import 'package:doomless/features/sunset_engine/presentation/sunset_provider.dart';
import 'package:doomless/features/settings/data/preferences_repository.dart';
import 'package:doomless/features/onboarding/presentation/welcome_screen.dart';
import 'package:doomless/features/sleep_companion/presentation/sleep_companion_screen.dart';
import 'package:doomless/features/home/presentation/dashboard_screen.dart';
import 'package:doomless/features/morning_reflection/presentation/morning_reflection_screen.dart';
import 'package:doomless/platform/background_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  final prefs = await SharedPreferences.getInstance();
  
  // Force reset for testing so the user sees the Onboarding & Permissions flow!
  await prefs.clear();

  try {
    await initializeService();
  } catch (e, st) {
    debugPrint("Failed to initialize background service: $e\n$st");
  }

  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
      ],
      child: const DoomLessApp(),
    ),
  );
}

class DoomLessApp extends ConsumerWidget {
  const DoomLessApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final prefsRepo = ref.watch(preferencesRepositoryProvider);
    final isOnboardingComplete = prefsRepo.isOnboardingComplete;
    final intensity = ref.watch(sunsetEngineProvider);

    Widget homeScreen;
    if (!isOnboardingComplete) {
      homeScreen = const WelcomeScreen();
    } else {
      final now = DateTime.now();
      final lastReflection = prefsRepo.getLastReflectionDate();
      
      bool hasViewedToday = false;
      if (lastReflection != null) {
        hasViewedToday = lastReflection.year == now.year && 
                         lastReflection.month == now.month && 
                         lastReflection.day == now.day;
      }
      
      final isMorning = now.hour >= 6 && now.hour < 12;

      if (isMorning && !hasViewedToday) {
        homeScreen = const MorningReflectionScreen();
      } else if (intensity >= 0.99) {
        homeScreen = const SleepCompanionScreen();
      } else {
        homeScreen = const DashboardScreen();
      }
    }

    return MaterialApp(
      title: 'DoomLess',
      theme: AppTheme.darkTheme,
      home: homeScreen,
    );
  }
}
