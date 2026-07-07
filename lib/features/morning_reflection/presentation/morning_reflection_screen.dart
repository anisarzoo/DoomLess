import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:doomless/features/settings/data/preferences_repository.dart';
import 'package:doomless/features/home/presentation/dashboard_screen.dart';
import 'package:doomless/core/theme/color_tokens.dart';
import 'package:doomless/core/database/doomless_database.dart';

class MorningReflectionScreen extends ConsumerStatefulWidget {
  const MorningReflectionScreen({super.key});

  @override
  ConsumerState<MorningReflectionScreen> createState() => _MorningReflectionScreenState();
}

class _MorningReflectionScreenState extends ConsumerState<MorningReflectionScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fadeAnimation;
  late final Animation<Offset> _slideAnimation;
  SleepLog? _lastLog;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: const Interval(0.2, 1.0, curve: Curves.easeInOutCubic)),
    );

    _slideAnimation = Tween<Offset>(begin: const Offset(0, 0.05), end: Offset.zero).animate(
      CurvedAnimation(parent: _controller, curve: const Interval(0.0, 1.0, curve: Curves.easeInOutCubic)),
    );

    _controller.forward();
  }

  Future<void> _loadData() async {
    final db = ref.read(doomlessDatabaseProvider);
    final log = await db.getLatestLog();
    if (mounted) {
      setState(() {
        _lastLog = log;
        _isLoading = false;
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        backgroundColor: ColorTokens.background,
        body: Center(child: CircularProgressIndicator(color: ColorTokens.primaryAccent)),
      );
    }
    
    final supportiveMessage = _lastLog != null 
        ? "Your wind-down lasted ${_lastLog!.windDownDurationMinutes} minutes last night — right in your comfort zone. Every night is different, and you made a conscious choice to rest."
        : "You gave your brain a break last night. Every night is different, and you made a conscious choice to rest.";

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF1A1A2E), // Muted dark blue
              Color(0xFF2A2025), // Hint of warm sunrise
              ColorTokens.background, // Back to charcoal
            ],
            stops: [0.0, 0.5, 1.0],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(32.0),
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, child) {
                return Opacity(
                  opacity: _fadeAnimation.value,
                  child: SlideTransition(
                    position: _slideAnimation,
                    child: child,
                  ),
                );
              },
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Spacer(),
                  const Icon(Icons.wb_sunny_outlined, size: 80, color: ColorTokens.secondaryAccent),
                  const SizedBox(height: 32),
                  Text(
                    'Good Morning.',
                    style: Theme.of(context).textTheme.displayLarge?.copyWith(
                      color: ColorTokens.textPrimary,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 24),
                  Text(
                    supportiveMessage,
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      color: ColorTokens.textSecondary,
                      height: 1.5,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const Spacer(),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: ColorTokens.surface,
                      foregroundColor: ColorTokens.textPrimary,
                      padding: const EdgeInsets.symmetric(vertical: 20),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(24),
                        side: BorderSide(color: Colors.white12, width: 1),
                      ),
                      elevation: 0,
                    ),
                    onPressed: () async {
                      await ref.read(preferencesRepositoryProvider).setLastReflectionDate(DateTime.now());
                      
                      if (context.mounted) {
                        Navigator.of(context).pushReplacement(
                          PageRouteBuilder(
                            pageBuilder: (context, animation, secondaryAnimation) => const DashboardScreen(),
                            transitionsBuilder: (context, animation, secondaryAnimation, child) {
                              return FadeTransition(opacity: animation, child: child);
                            },
                          ),
                        );
                      }
                    },
                    child: const Text('Start My Day', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
