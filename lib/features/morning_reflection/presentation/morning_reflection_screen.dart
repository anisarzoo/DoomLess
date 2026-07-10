import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:doomless/features/settings/data/preferences_repository.dart';
import 'package:doomless/features/home/presentation/dashboard_screen.dart';
import 'package:doomless/core/theme/color_tokens.dart';
import 'package:doomless/core/database/doomless_database.dart';

class MorningReflectionScreen extends ConsumerStatefulWidget {
  const MorningReflectionScreen({super.key});

  @override
  ConsumerState<MorningReflectionScreen> createState() => _MorningReflectionScreenState();
}

class _MorningReflectionScreenState extends ConsumerState<MorningReflectionScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fadeAnimation;
  late final Animation<Offset> _slideAnimation;
  SleepLog? _lastLog;
  bool _isLoading = true;
  int _selectedRating = 0; // 0 = unrated, 1-5 = moons

  @override
  void initState() {
    super.initState();
    _loadData();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: const Interval(0.1, 1.0, curve: Curves.easeInOutCubic)),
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

  String _getRatingFeedback() {
    switch (_selectedRating) {
      case 5:
        return 'Incredible rest! Your brain restored deeply.';
      case 4:
        return 'Great sleep! Consistent wind-down makes a real difference.';
      case 3:
        return 'Solid night. Every wind-down builds healthier habits.';
      case 2:
      case 1:
        return "That's okay. Tonight is a fresh start for calm rest.";
      default:
        return 'Tap a moon to log how rested you feel this morning';
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        backgroundColor: ColorTokens.background,
        body: Center(child: CircularProgressIndicator(color: ColorTokens.primaryAccent)),
      );
    }

    final durationMins = _lastLog?.windDownDurationMinutes ?? 45;
    final supportiveMessage =
        "Last night you gave your brain $durationMins minutes of gentle, unstimulating wind-down before rest.";

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF241C28), // Soft sunrise purple
              Color(0xFF181520), // Mid dawn twilight
              ColorTokens.background,
            ],
            stops: [0.0, 0.45, 1.0],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 28.0, vertical: 20.0),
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
                  const SizedBox(height: 16),
                  const Center(
                    child: Icon(
                      Icons.wb_sunny_outlined,
                      size: 64,
                      color: ColorTokens.secondaryAccent,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'Good Morning.',
                    style: GoogleFonts.fraunces(
                      fontSize: 40,
                      fontWeight: FontWeight.w400,
                      color: ColorTokens.textPrimary,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    supportiveMessage,
                    style: GoogleFonts.dmSans(
                      fontSize: 16,
                      color: ColorTokens.textSecondary.withValues(alpha: 0.8),
                      height: 1.5,
                    ),
                    textAlign: TextAlign.center,
                  ),

                  const SizedBox(height: 36),

                  // Interactive Sleep Quality Card
                  Container(
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      color: const Color(0xFF151724),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.08),
                      ),
                    ),
                    child: Column(
                      children: [
                        Text(
                          'How rested do you feel?',
                          style: GoogleFonts.dmSans(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: ColorTokens.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 18),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: List.generate(5, (index) {
                            final moonRating = index + 1;
                            final isSelected = moonRating <= _selectedRating;
                            return GestureDetector(
                              onTap: () {
                                setState(() {
                                  _selectedRating = moonRating;
                                });
                              },
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 6.0),
                                child: AnimatedScale(
                                  scale: _selectedRating == moonRating ? 1.2 : 1.0,
                                  duration: const Duration(milliseconds: 200),
                                  child: Icon(
                                    isSelected ? Icons.nightlight_round : Icons.nightlight_outlined,
                                    size: 36,
                                    color: isSelected
                                        ? ColorTokens.primaryAccent
                                        : ColorTokens.textSecondary.withValues(alpha: 0.35),
                                  ),
                                ),
                              ),
                            );
                          }),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          _getRatingFeedback(),
                          style: GoogleFonts.dmSans(
                            fontSize: 13,
                            color: _selectedRating > 0
                                ? ColorTokens.primaryAccent
                                : ColorTokens.textSecondary.withValues(alpha: 0.6),
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),

                  const Spacer(),

                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: ColorTokens.primaryAccent,
                      foregroundColor: const Color(0xFF0F0F14),
                      padding: const EdgeInsets.symmetric(vertical: 18),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                      elevation: 0,
                    ),
                    onPressed: () async {
                      await ref
                          .read(preferencesRepositoryProvider)
                          .setLastReflectionDate(DateTime.now());

                      if (context.mounted) {
                        Navigator.of(context).pushReplacement(
                          PageRouteBuilder(
                            pageBuilder: (context, animation, secondaryAnimation) =>
                                const DashboardScreen(),
                            transitionsBuilder: (context, animation, secondaryAnimation, child) {
                              return FadeTransition(opacity: animation, child: child);
                            },
                          ),
                        );
                      }
                    },
                    child: Text(
                      'Start My Day',
                      style: GoogleFonts.dmSans(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
