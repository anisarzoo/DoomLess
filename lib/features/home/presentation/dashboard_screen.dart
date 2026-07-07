import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:doomless/features/sunset_engine/presentation/sunset_provider.dart';
import 'package:doomless/features/settings/data/preferences_repository.dart';
import 'package:doomless/features/settings/presentation/settings_screen.dart';
import 'package:doomless/core/theme/color_tokens.dart';
import 'package:doomless/platform/android/accessibility_channel.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _hasAccessibilityPermission = true;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 8),
    )..repeat();
    
    _checkPermissions();
    
    // Refresh UI every minute to keep countdown accurate
    _timer = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  Future<void> _checkPermissions() async {
    final hasPerm = await AccessibilityChannel.isAccessibilityEnabled();
    if (mounted) {
      setState(() {
        _hasAccessibilityPermission = hasPerm;
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _timer?.cancel();
    super.dispose();
  }

  String _getTimeUntilSunset(DateTime bedtime) {
    final now = DateTime.now();
    var sunsetStart = DateTime(now.year, now.month, now.day, bedtime.hour, bedtime.minute)
        .subtract(const Duration(minutes: 90));

    if (sunsetStart.isBefore(now) && now.difference(sunsetStart).inHours > 12) {
       // Target must be tomorrow
       sunsetStart = sunsetStart.add(const Duration(days: 1));
    } else if (sunsetStart.isAfter(now) && sunsetStart.difference(now).inHours > 12) {
       // Target must have been yesterday
       sunsetStart = sunsetStart.subtract(const Duration(days: 1));
    }

    final diff = sunsetStart.difference(now);
    if (diff.isNegative) {
      return "Sunset is active";
    }

    final hours = diff.inHours;
    final minutes = diff.inMinutes.remainder(60);
    
    if (hours > 0) {
      return "Sunset begins in ${hours}h ${minutes}m";
    }
    return "Sunset begins in ${minutes}m";
  }

  Future<void> _pickBedtime(BuildContext context, DateTime currentBedtime) async {
    final initialTime = TimeOfDay.fromDateTime(currentBedtime);
    final newTime = await showTimePicker(
      context: context,
      initialTime: initialTime,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            timePickerTheme: TimePickerThemeData(
              backgroundColor: ColorTokens.surface,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
            ),
          ),
          child: child!,
        );
      },
    );
    
    if (newTime != null) {
      await ref.read(preferencesRepositoryProvider).setBedtime(newTime.hour, newTime.minute);
      ref.invalidate(sunsetEngineProvider);
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final intensity = ref.watch(sunsetEngineProvider);
    final bedtime = ref.read(preferencesRepositoryProvider).getBedtime();
    final timeString = bedtime != null 
        ? TimeOfDay.fromDateTime(bedtime).format(context)
        : 'Not set';

    final primaryColor = Theme.of(context).colorScheme.primary;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text('DoomLess'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const SettingsScreen()),
              ).then((_) => _checkPermissions()); // Re-check when coming back
            },
          ),
        ],
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: intensity > 0 
                ? [
                    const Color(0xFF0F0F14),
                    primaryColor.withValues(alpha: 0.05 + (intensity * 0.15)),
                  ]
                : [
                    const Color(0xFF1A1A2E),
                    const Color(0xFF0F0F14),
                  ],
          ),
        ),
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (!_hasAccessibilityPermission)
                GestureDetector(
                  onTap: () {
                    const platform = MethodChannel('com.doomless.app/accessibility');
                    platform.invokeMethod('openAccessibilitySettings');
                  },
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: ColorTokens.danger.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: ColorTokens.danger.withValues(alpha: 0.3)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.warning_amber_rounded, color: ColorTokens.danger),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: const [
                              Text('System Permission Missing', style: TextStyle(fontWeight: FontWeight.bold, color: ColorTokens.danger)),
                              Text('DoomLess cannot dim your screen. Tap to fix.', style: TextStyle(fontSize: 12, color: Colors.white70)),
                            ],
                          ),
                        ),
                        const Icon(Icons.chevron_right, color: ColorTokens.danger),
                      ],
                    ),
                  ),
                ),
                
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(32.0),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Spacer(),
                      AnimatedBuilder(
                        animation: _controller,
                        builder: (context, child) {
                          return Transform.translate(
                            offset: Offset(0, math.sin(_controller.value * 2 * math.pi) * 8),
                            child: child,
                          );
                        },
                        child: Icon(
                          intensity > 0 ? Icons.nights_stay : Icons.wb_sunny_outlined,
                          size: 100,
                          color: intensity > 0 ? primaryColor : Colors.white30,
                        ),
                      ),
                      const SizedBox(height: 32),
                      Text(
                        intensity > 0 ? 'Winding Down' : 'Daytime Active',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.displayMedium,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        intensity > 0 
                            ? 'Sunset Progress: ${(intensity * 100).toInt()}%'
                            : (bedtime != null ? _getTimeUntilSunset(bedtime) : 'The Sunset Engine is waiting'),
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          color: intensity > 0 ? primaryColor : Colors.white70,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Center(
                        child: ActionChip(
                          avatar: const Icon(Icons.bedtime, size: 16),
                          label: Text('Target Bedtime: $timeString'),
                          backgroundColor: Colors.white10,
                          side: BorderSide.none,
                          onPressed: () {
                            if (bedtime != null) {
                              _pickBedtime(context, bedtime);
                            }
                          },
                        ),
                      ),
                      const Spacer(),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
