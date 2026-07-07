import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:doomless/features/sunset_engine/presentation/sunset_provider.dart';
import 'package:doomless/features/settings/data/preferences_repository.dart';
import 'package:doomless/features/settings/presentation/settings_screen.dart';
import 'package:doomless/core/theme/color_tokens.dart';
import 'package:doomless/platform/android/accessibility_channel.dart';
import 'package:doomless/features/sleep_companion/presentation/sleep_companion_screen.dart';
import 'package:doomless/core/database/doomless_database.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _controller;
  bool _hasAccessibilityPermission = true;
  Timer? _timer;
  List<SleepLog> _recentLogs = [];
  bool _isLoadingLogs = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 8),
    )..repeat();
    
    _checkPermissions();
    _loadLogs();
    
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

  Future<void> _loadLogs() async {
    final db = ref.read(doomlessDatabaseProvider);
    final logs = await db.getAllLogs();
    if (mounted) {
      setState(() {
        _recentLogs = logs;
        _isLoadingLogs = false;
      });
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkPermissions();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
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

  bool _isMorning() {
    final now = DateTime.now();
    return now.hour >= 5 && now.hour < 12;
  }

  Future<void> _pickBedtime(BuildContext context, DateTime? currentBedtime) async {
    final initialDateTime = currentBedtime ?? 
        DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day, 23, 0);
        
    DateTime tempTime = initialDateTime;

    await showModalBottomSheet(
      context: context,
      backgroundColor: ColorTokens.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (BuildContext builder) {
        return Container(
          height: 340,
          padding: const EdgeInsets.only(top: 8.0),
          child: Column(
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Set Bedtime',
                style: GoogleFonts.fraunces(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              Expanded(
                child: CupertinoTheme(
                  data: CupertinoThemeData(
                    textTheme: CupertinoTextThemeData(
                      dateTimePickerTextStyle: TextStyle(
                        color: ColorTokens.textPrimary,
                        fontSize: 22,
                      ),
                    ),
                  ),
                  child: CupertinoDatePicker(
                    mode: CupertinoDatePickerMode.time,
                    initialDateTime: initialDateTime,
                    onDateTimeChanged: (DateTime newDateTime) {
                      tempTime = newDateTime;
                    },
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                child: FilledButton(
                  onPressed: () {
                    Navigator.of(context).pop(tempTime);
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: ColorTokens.primaryAccent,
                    minimumSize: const Size(double.infinity, 56),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: const Text('Save Bedtime', style: TextStyle(color: ColorTokens.background, fontWeight: FontWeight.bold, fontSize: 16)),
                ),
              ),
            ],
          ),
        );
      },
    ).then((selectedTime) async {
      if (selectedTime != null && selectedTime is DateTime) {
        await ref.read(preferencesRepositoryProvider).setBedtime(selectedTime.hour, selectedTime.minute);
        ref.invalidate(sunsetEngineProvider);
        if (mounted) setState(() {});
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final intensityState = ref.watch(sunsetEngineProvider);
    final intensity = intensityState.progress;
    final bedtime = ref.read(preferencesRepositoryProvider).getBedtime();
    final timeString = bedtime != null 
        ? TimeOfDay.fromDateTime(bedtime).format(context)
        : 'Not set';

    final isCognitiveEnabled = ref.watch(preferencesRepositoryProvider).isCognitiveModuleEnabled;
    if (intensity >= 1.0 && isCognitiveEnabled) {
      return const SleepCompanionScreen();
    }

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
                      const SizedBox(height: 32),
                      if (intensity == 0)
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: FilledButton(
                            onPressed: () {
                              ref.read(sunsetEngineProvider.notifier).startManualSunset();
                            },
                            style: FilledButton.styleFrom(
                              backgroundColor: ColorTokens.primaryAccent,
                              minimumSize: const Size(double.infinity, 64),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(24),
                              ),
                            ),
                            child: const Text('Start Sunset Now', style: TextStyle(color: ColorTokens.background, fontWeight: FontWeight.bold, fontSize: 18)),
                          ),
                        )
                      else
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: OutlinedButton(
                            onPressed: () {
                              ref.read(sunsetEngineProvider.notifier).stopManualSunset();
                            },
                            style: OutlinedButton.styleFrom(
                              foregroundColor: ColorTokens.textPrimary,
                              side: const BorderSide(color: Colors.white24, width: 2),
                              minimumSize: const Size(double.infinity, 64),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(24),
                              ),
                            ),
                            child: const Text('Stop Wind-Down', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                          ),
                        ),
                        if (!_isLoadingLogs && _recentLogs.isNotEmpty && intensity == 0 && !_isMorning()) ...[
                          const SizedBox(height: 24),
                          Container(
                            margin: const EdgeInsets.symmetric(horizontal: 16),
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.05),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('Last Sunset', style: TextStyle(color: Colors.white54, fontSize: 12)),
                                    Text('${_recentLogs.last.windDownDurationMinutes} min', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                                  ],
                                ),
                                const Icon(Icons.show_chart, color: Colors.white54),
                              ],
                            ),
                          ),
                        ],
                      const SizedBox(height: 16),
                      Center(
                        child: ActionChip(
                          avatar: const Icon(Icons.bedtime, size: 16),
                          label: Text('Target Bedtime: $timeString'),
                          backgroundColor: Colors.white10,
                          side: BorderSide.none,
                          onPressed: () => _pickBedtime(context, bedtime),
                        ),
                      ),
                      if (intensity == 0 && _isMorning()) ...[
                        const SizedBox(height: 32),
                        Container(
                          margin: const EdgeInsets.symmetric(horizontal: 16),
                          padding: const EdgeInsets.all(24),
                          decoration: BoxDecoration(
                            color: ColorTokens.success.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(color: ColorTokens.success.withValues(alpha: 0.3)),
                          ),
                          child: Column(
                            children: [
                              const Icon(Icons.wb_twilight, color: ColorTokens.success, size: 32),
                              const SizedBox(height: 12),
                              Text(
                                "Good morning.",
                                style: GoogleFonts.fraunces(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                  color: ColorTokens.success,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                "Every sunset brings a new dawn. You successfully gave your brain a break last night.",
                                textAlign: TextAlign.center,
                                style: TextStyle(color: ColorTokens.textSecondary),
                              ),
                            ],
                          ),
                        ),
                      ],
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
