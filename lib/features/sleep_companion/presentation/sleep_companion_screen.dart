import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:doomless/core/theme/color_tokens.dart';
import 'package:doomless/features/sunset_engine/presentation/sunset_provider.dart';
import 'package:doomless/core/database/doomless_database.dart';

class SleepCompanionScreen extends ConsumerStatefulWidget {
  const SleepCompanionScreen({super.key});

  @override
  ConsumerState<SleepCompanionScreen> createState() => _SleepCompanionScreenState();
}

class _SleepCompanionScreenState extends ConsumerState<SleepCompanionScreen>
    with TickerProviderStateMixin {
  late final AnimationController _breathingController;
  late final AnimationController _auroraController;
  late final Animation<double> _scaleAnimation;
  late final Animation<double> _opacityAnimation;

  Timer? _clockTimer;
  DateTime _currentTime = DateTime.now();
  bool _isPitchBlackMode = false;

  @override
  void initState() {
    super.initState();
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        setState(() {
          _currentTime = DateTime.now();
        });
      }
    });

    _auroraController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 12),
    )..repeat(reverse: true);

    // 8-second breathing cycle (4 sec inhale, 4 sec exhale)
    _breathingController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 8),
    )..repeat(reverse: true);

    _scaleAnimation = Tween<double>(begin: 0.88, end: 1.15).animate(
      CurvedAnimation(parent: _breathingController, curve: Curves.easeInOutCubic),
    );

    _opacityAnimation = Tween<double>(begin: 0.25, end: 0.75).animate(
      CurvedAnimation(parent: _breathingController, curve: Curves.easeInOutCubic),
    );
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    _auroraController.dispose();
    _breathingController.dispose();
    super.dispose();
  }

  String _getBreathingText() {
    final progress = _breathingController.value;
    if (_breathingController.status == AnimationStatus.forward) {
      if (progress < 0.85) return 'Inhale gently...';
      return 'Hold peacefully...';
    } else {
      if (progress > 0.15) return 'Exhale slowly...';
      return 'Rest...';
    }
  }

  String _formatClock(DateTime time) {
    final hour = time.hour > 12
        ? time.hour - 12
        : (time.hour == 0 ? 12 : time.hour);
    final minute = time.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  @override
  Widget build(BuildContext context) {
    if (_isPitchBlackMode) {
      return GestureDetector(
        onTap: () => setState(() => _isPitchBlackMode = false),
        child: Scaffold(
          backgroundColor: Colors.black,
          body: Center(
            child: Text(
              _formatClock(_currentTime),
              style: GoogleFonts.fraunces(
                fontSize: 36,
                fontWeight: FontWeight.w300,
                color: const Color(0xFFF5A623).withValues(alpha: 0.15),
              ),
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFF090A0E), // Ultra deep bedside dark
      body: Stack(
        children: [
          // Ambient aurora subtle warm glow background
          AnimatedBuilder(
            animation: _auroraController,
            builder: (context, child) {
              return Positioned(
                top: -80 + (_auroraController.value * 40),
                left: -60 + (_auroraController.value * 30),
                child: Container(
                  width: 320,
                  height: 320,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        ColorTokens.primaryAccent.withValues(alpha: 0.08),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              );
            },
          ),

          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 28.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Spacer(),

                  // Bedtime Clock Header
                  Text(
                    _formatClock(_currentTime),
                    style: GoogleFonts.fraunces(
                      fontSize: 56,
                      fontWeight: FontWeight.w300,
                      color: ColorTokens.textPrimary.withValues(alpha: 0.85),
                      letterSpacing: 1.5,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Your sunset is complete. The night is quiet.',
                    style: GoogleFonts.dmSans(
                      fontSize: 15,
                      color: ColorTokens.textSecondary.withValues(alpha: 0.6),
                    ),
                  ),

                  const SizedBox(height: 52),

                  // Guided Breathing Circle
                  AnimatedBuilder(
                    animation: _breathingController,
                    builder: (context, child) {
                      return SizedBox(
                        width: 220,
                        height: 220,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            // Outer ripple
                            Opacity(
                              opacity: _opacityAnimation.value * 0.4,
                              child: Transform.scale(
                                scale: _scaleAnimation.value * 1.25,
                                child: Container(
                                  width: 170,
                                  height: 170,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: ColorTokens.primaryAccent.withValues(alpha: 0.35),
                                      width: 1.5,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            // Inner breathing circle
                            Opacity(
                              opacity: _opacityAnimation.value,
                              child: Transform.scale(
                                scale: _scaleAnimation.value,
                                child: Container(
                                  width: 140,
                                  height: 140,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: ColorTokens.primaryAccent.withValues(alpha: 0.15),
                                    border: Border.all(
                                      color: ColorTokens.primaryAccent,
                                      width: 2,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: ColorTokens.primaryAccent.withValues(alpha: 0.2),
                                        blurRadius: 30,
                                        spreadRadius: 4,
                                      ),
                                    ],
                                  ),
                                  child: Center(
                                    child: Icon(
                                      Icons.nightlight_round,
                                      color: ColorTokens.primaryAccent.withValues(alpha: 0.8),
                                      size: 36,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),

                  const SizedBox(height: 40),

                  AnimatedBuilder(
                    animation: _breathingController,
                    builder: (context, child) {
                      return Text(
                        _getBreathingText(),
                        style: GoogleFonts.fraunces(
                          fontSize: 22,
                          fontWeight: FontWeight.w400,
                          color: ColorTokens.textPrimary.withValues(alpha: 0.75),
                        ),
                      );
                    },
                  ),

                  const Spacer(),

                  // Ready for Sleep Action Button
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF1F1B24),
                        foregroundColor: ColorTokens.primaryAccent,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                          side: BorderSide(
                            color: ColorTokens.primaryAccent.withValues(alpha: 0.35),
                          ),
                        ),
                        elevation: 0,
                      ),
                      onPressed: () async {
                        // Log successful sunset sleep session
                        final db = ref.read(doomlessDatabaseProvider);
                        await db.insertSleepLog(
                          SleepLogsCompanion.insert(
                            date: DateTime.now(),
                            windDownDurationMinutes: 45,
                            success: true,
                          ),
                        );
                        setState(() {
                          _isPitchBlackMode = true;
                        });
                      },
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.bedtime_outlined, size: 22),
                          const SizedBox(width: 10),
                          Text(
                            'Enter Bedside Sleep Mode',
                            style: GoogleFonts.dmSans(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  TextButton(
                    onPressed: () {
                      ref.read(sunsetEngineProvider.notifier).cancelSunset();
                    },
                    child: Text(
                      'Cancel Sunset & Return',
                      style: GoogleFonts.dmSans(
                        color: ColorTokens.textSecondary.withValues(alpha: 0.45),
                        fontSize: 14,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
