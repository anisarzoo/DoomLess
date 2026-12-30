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
import 'package:doomless/platform/android/accessibility_channel.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final prefs = await SharedPreferences.getInstance();
  await AccessibilityChannel.syncSchedule();

  runApp(
    ProviderScope(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      child: const DoomLessApp(),
    ),
  );
}

/// Root widget routing between onboarding, morning reflection, sleep companion,
/// and the circadian dashboard.
class DoomLessApp extends ConsumerStatefulWidget {
  const DoomLessApp({super.key});

  @override
  ConsumerState<DoomLessApp> createState() => _DoomLessAppState();
}

class _DoomLessAppState extends ConsumerState<DoomLessApp> {
  final _navigatorKey = GlobalKey<NavigatorState>();

  @override
  void initState() {
    super.initState();
    AccessibilityChannel.setRouteListener(_handleRoute);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final initialRoute = await AccessibilityChannel.consumeInitialRoute();
      if (initialRoute != null) {
        _handleRoute(initialRoute);
      }
    });
  }

  @override
  void dispose() {
    AccessibilityChannel.setRouteListener(null);
    super.dispose();
  }

  void _handleRoute(String route) {
    if (!mounted || route != 'morning_reflection') return;
    final prefsRepo = ref.read(preferencesRepositoryProvider);
    if (!prefsRepo.isOnboardingComplete) return;
    _navigatorKey.currentState?.push(
      PageRouteBuilder(
        pageBuilder: (_, _, _) => const MorningReflectionScreen(),
        transitionsBuilder: (_, animation, _, child) =>
            FadeTransition(opacity: animation, child: child),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final prefsRepo = ref.watch(preferencesRepositoryProvider);
    final isOnboardingComplete = prefsRepo.isOnboardingComplete;
    final sunsetState = ref.watch(sunsetEngineProvider);
    final intensity = sunsetState.progress;

    Widget homeScreen;
    if (!isOnboardingComplete) {
      homeScreen = const WelcomeScreen();
    } else {
      final now = DateTime.now();
      final lastReflection = prefsRepo.getLastReflectionDate();
      final hasViewedToday =
          lastReflection != null &&
          lastReflection.year == now.year &&
          lastReflection.month == now.month &&
          lastReflection.day == now.day;
      final isMorning = now.hour >= 6 && now.hour < 12;

      if (isMorning && !hasViewedToday) {
        homeScreen = const MorningReflectionScreen();
      } else if (intensity >= 1.0 && prefsRepo.isCognitiveModuleEnabled) {
        homeScreen = const SleepCompanionScreen();
      } else {
        homeScreen = const DashboardScreen();
      }
    }

    return MaterialApp(
      navigatorKey: _navigatorKey,
      title: 'DoomLess',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      builder: (context, child) {
        if (!prefsRepo.isLargeTextEnabled || child == null) {
          return child ?? const SizedBox.shrink();
        }
        final media = MediaQuery.of(context);
        final currentScale = media.textScaler.scale(1.0);
        final targetScale = currentScale < 1.12 ? 1.12 : currentScale;
        return MediaQuery(
          data: media.copyWith(textScaler: TextScaler.linear(targetScale)),
          child: child,
        );
      },
      home: homeScreen,
    );
  }
}
