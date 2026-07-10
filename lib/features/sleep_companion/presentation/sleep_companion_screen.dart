import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:doomless/core/theme/color_tokens.dart';
import 'package:doomless/features/sunset_engine/presentation/sunset_provider.dart';

class SleepCompanionScreen extends ConsumerStatefulWidget {
  const SleepCompanionScreen({super.key});

  @override
  ConsumerState<SleepCompanionScreen> createState() => _SleepCompanionScreenState();
}

class _SleepCompanionScreenState extends ConsumerState<SleepCompanionScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _breathingController;
  late final Animation<double> _scaleAnimation;
  late final Animation<double> _opacityAnimation;

  @override
  void initState() {
    super.initState();
    _breathingController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4), // 4 seconds in, 4 seconds out
    )..repeat(reverse: true);

    _scaleAnimation = Tween<double>(begin: 0.95, end: 1.05).animate(
      CurvedAnimation(parent: _breathingController, curve: Curves.easeInOutCubic),
    );

    _opacityAnimation = Tween<double>(begin: 0.4, end: 0.8).animate(
      CurvedAnimation(parent: _breathingController, curve: Curves.easeInOutCubic),
    );
  }

  @override
  void dispose() {
    _breathingController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ColorTokens.background, // True black for sleep companion
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedBuilder(
                animation: _breathingController,
                builder: (context, child) {
                  return Opacity(
                    opacity: _opacityAnimation.value,
                    child: Transform.scale(
                      scale: _scaleAnimation.value,
                      child: Container(
                        width: 120,
                        height: 120,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: ColorTokens.primaryAccent.withValues(alpha: 0.2),
                          border: Border.all(
                            color: ColorTokens.primaryAccent,
                            width: 2,
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 64),
              Text(
                "Time for rest.",
                style: GoogleFonts.fraunces(
                  fontSize: 28,
                  fontWeight: FontWeight.w500,
                  color: ColorTokens.textPrimary.withValues(alpha: 0.7),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                "Inhale gently... exhale slowly.",
                style: GoogleFonts.dmSans(
                  fontSize: 16,
                  color: ColorTokens.textSecondary.withValues(alpha: 0.5),
                ),
              ),
              const SizedBox(height: 64),
              TextButton(
                onPressed: () {
                  // User wants to cancel and go back
                  ref.read(sunsetEngineProvider.notifier).cancelSunset();
                },
                child: Text(
                  "Cancel Sunset",
                  style: GoogleFonts.dmSans(
                    color: ColorTokens.textSecondary.withValues(alpha: 0.3),
                  ),
                ),
              )
            ],
          ),
        ),
      ),
    );
  }
}
