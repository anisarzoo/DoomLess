import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:doomless/features/settings/data/preferences_repository.dart';
import 'package:doomless/features/home/presentation/dashboard_screen.dart';
import 'package:doomless/core/theme/color_tokens.dart';
import 'package:doomless/core/database/doomless_database.dart';
import 'package:drift/drift.dart' hide Column;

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
  final Set<String> _selectedFactors = {};

  final List<String> _availableFactors = [
    'Fell asleep fast',
    'Read a book',
    'Felt calm',
    'Screen-free room',
    'Woke refreshed',
  ];

  @override
  void initState() {
    super.initState();
    _loadData();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOutCubic),
    );

    _slideAnimation = Tween<Offset>(begin: const Offset(0, 0.05), end: Offset.zero).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOutCubic),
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
        return 'Deeply restored! Your brain rested peacefully.';
      case 4:
        return 'Great sleep! Gentle wind-down makes a real difference.';
      case 3:
        return 'Solid rest. Every wind-down builds healthier habits.';
      case 2:
      case 1:
        return "That's okay. Tonight is a fresh start for calm rest.";
      default:
        return 'Tap a moon to reflect on how rested you feel';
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

    return Scaffold(
      backgroundColor: ColorTokens.background,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF241C2C), // Soft sunrise plum
              Color(0xFF161420), // Twilight dawn
              ColorTokens.background,
            ],
            stops: [0.0, 0.4, 1.0],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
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
                  const SizedBox(height: 12),
                  const Center(
                    child: Icon(
                      Icons.wb_sunny_outlined,
                      size: 52,
                      color: ColorTokens.secondaryAccent,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'Good Morning',
                    style: GoogleFonts.fraunces(
                      fontSize: 36,
                      fontWeight: FontWeight.w600,
                      color: ColorTokens.textPrimary,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Last night you gave your brain $durationMins minutes of gentle, unstimulating wind-down before rest.',
                    style: GoogleFonts.dmSans(
                      fontSize: 15,
                      color: ColorTokens.textSecondary,
                      height: 1.45,
                    ),
                    textAlign: TextAlign.center,
                  ),

                  const SizedBox(height: 28),

                  // Sleep Quality Moon Rating Card
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: ColorTokens.surface,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: ColorTokens.surfaceBorder),
                    ),
                    child: Column(
                      children: [
                        Text(
                          'How rested do you feel?',
                          style: GoogleFonts.dmSans(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: ColorTokens.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: List.generate(5, (index) {
                            final moonRating = index + 1;
                            final isSelected = moonRating <= _selectedRating;
                            return GestureDetector(
                              onTap: () {
                                HapticFeedback.selectionClick();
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
                                    size: 34,
                                    color: isSelected
                                        ? ColorTokens.primaryAccent
                                        : ColorTokens.textTertiary,
                                  ),
                                ),
                              ),
                            );
                          }),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          _getRatingFeedback(),
                          style: GoogleFonts.dmSans(
                            fontSize: 13,
                            color: _selectedRating > 0
                                ? ColorTokens.primaryAccent
                                : ColorTokens.textSecondary,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 18),

                  // Helpful Wind-Down Factors Tags Card
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: ColorTokens.surface,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: ColorTokens.surfaceBorder),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'What helped you wind down?',
                          style: GoogleFonts.dmSans(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: ColorTokens.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: _availableFactors.map((factor) {
                            final isChecked = _selectedFactors.contains(factor);
                            return GestureDetector(
                              onTap: () {
                                HapticFeedback.selectionClick();
                                setState(() {
                                  if (isChecked) {
                                    _selectedFactors.remove(factor);
                                  } else {
                                    _selectedFactors.add(factor);
                                  }
                                });
                              },
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                                decoration: BoxDecoration(
                                  color: isChecked
                                      ? ColorTokens.primaryAccent.withValues(alpha: 0.15)
                                      : ColorTokens.surfaceSubtle,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: isChecked
                                        ? ColorTokens.primaryAccent
                                        : ColorTokens.surfaceBorder,
                                  ),
                                ),
                                child: Text(
                                  factor,
                                  style: GoogleFonts.dmSans(
                                    fontSize: 12,
                                    fontWeight: isChecked ? FontWeight.w700 : FontWeight.w500,
                                    color: isChecked
                                        ? ColorTokens.primaryAccent
                                        : ColorTokens.textSecondary,
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ],
                    ),
                  ),

                  const Spacer(),

                  ElevatedButton(
                    onPressed: () async {
                      HapticFeedback.mediumImpact();

                      // Persist rating & factors into the latest sleep log if available
                      final db = ref.read(doomlessDatabaseProvider);
                      if (_lastLog != null) {
                        await db.updateSleepLog(
                          _lastLog!.copyWith(
                            rating: Value(_selectedRating > 0 ? _selectedRating : null),
                            factors: Value(
                              _selectedFactors.isNotEmpty ? _selectedFactors.join(', ') : null,
                            ),
                          ),
                        );
                      }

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
                    child: const Text('Start My Day'),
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
