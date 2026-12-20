import 'package:drift/drift.dart' hide Column;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:doomless/features/settings/data/preferences_repository.dart';
import 'package:doomless/features/home/presentation/dashboard_screen.dart';
import 'package:doomless/core/theme/color_tokens.dart';
import 'package:doomless/core/theme/text_styles.dart';
import 'package:doomless/core/database/doomless_database.dart';

/// Next-morning reflection screen that updates last night's sleep log without
/// fabricating wind-down minutes or overwriting older historical entries.
class MorningReflectionScreen extends ConsumerStatefulWidget {
  const MorningReflectionScreen({super.key});

  @override
  ConsumerState<MorningReflectionScreen> createState() =>
      _MorningReflectionScreenState();
}

class _MorningReflectionScreenState
    extends ConsumerState<MorningReflectionScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fadeAnimation;
  late final Animation<Offset> _slideAnimation;

  SleepLog? _lastNightLog;
  bool _isLoading = true;
  int _selectedRating = 0;
  final Set<String> _selectedFactors = {};

  static const _availableFactors = [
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
      duration: const Duration(milliseconds: 500),
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOutCubic),
    );

    _slideAnimation =
        Tween<Offset>(begin: const Offset(0, 0.05), end: Offset.zero).animate(
          CurvedAnimation(parent: _controller, curve: Curves.easeInOutCubic),
        );

    _controller.forward();
  }

  Future<void> _loadData() async {
    final db = ref.read(doomlessDatabaseProvider);
    final cutoff = DateTime.now().subtract(const Duration(hours: 20));
    final log = await db.getLatestLogSince(cutoff);
    if (mounted) {
      setState(() {
        _lastNightLog = log;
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
        return 'Deeply restored! Your mind rested peacefully.';
      case 4:
        return 'Great rest. Gentle wind-downs add up over time.';
      case 3:
        return 'Solid night. Every calm evening is worth it.';
      case 2:
      case 1:
        return "That's okay — every night is different. Tonight is a fresh start.";
      default:
        return 'Tap a moon to reflect on how rested you feel';
    }
  }

  Future<void> _submitReflection() async {
    HapticFeedback.mediumImpact();
    final db = ref.read(doomlessDatabaseProvider);
    final hasInput = _selectedRating > 0 || _selectedFactors.isNotEmpty;

    if (_lastNightLog != null) {
      await db.updateSleepLog(
        _lastNightLog!.copyWith(
          rating: Value(_selectedRating > 0 ? _selectedRating : null),
          factors: Value(
            _selectedFactors.isNotEmpty ? _selectedFactors.join(', ') : null,
          ),
        ),
      );
    } else if (hasInput) {
      await db.insertSleepLog(
        SleepLogsCompanion.insert(
          date: DateTime.now(),
          windDownDurationMinutes: 0,
          success: false,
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
    ref.read(preferencesRevisionProvider.notifier).bump();

    if (mounted) {
      Navigator.of(context).pushReplacement(
        PageRouteBuilder(
          pageBuilder: (_, _, _) => const DashboardScreen(),
          transitionsBuilder: (_, animation, _, child) =>
              FadeTransition(opacity: animation, child: child),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        backgroundColor: ColorTokens.background,
        body: Center(
          child: CircularProgressIndicator(color: ColorTokens.primaryAccent),
        ),
      );
    }

    final summaryText =
        _lastNightLog != null && _lastNightLog!.windDownDurationMinutes > 0
        ? 'Last night you gave your brain ${_lastNightLog!.windDownDurationMinutes} minutes of gentle, unstimulating wind-down before rest.'
        : 'A fresh morning — take a calm moment to note how rested you feel.';

    return Scaffold(
      backgroundColor: ColorTokens.background,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF241C2C),
              Color(0xFF161420),
              ColorTokens.background,
            ],
            stops: [0.0, 0.4, 1.0],
          ),
        ),
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(
                  horizontal: 24.0,
                  vertical: 16.0,
                ),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: constraints.maxHeight - 32,
                  ),
                  child: IntrinsicHeight(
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
                            style: TextStyles.fraunces(
                              fontSize: 36,
                              fontWeight: FontWeight.w600,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            summaryText,
                            style: TextStyles.dmSans(
                              fontSize: 16,
                              color: ColorTokens.textSecondary,
                              height: 1.5,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 28),
                          Container(
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              color: ColorTokens.surface,
                              borderRadius: BorderRadius.circular(24),
                              border: Border.all(
                                color: ColorTokens.surfaceBorder,
                              ),
                            ),
                            child: Column(
                              children: [
                                Text(
                                  'How rested do you feel?',
                                  style: TextStyles.dmSans(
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
                                    final isSelected =
                                        moonRating <= _selectedRating;
                                    return GestureDetector(
                                      onTap: () {
                                        HapticFeedback.selectionClick();
                                        setState(
                                          () => _selectedRating = moonRating,
                                        );
                                      },
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 6.0,
                                        ),
                                        child: AnimatedScale(
                                          scale: _selectedRating == moonRating
                                              ? 1.2
                                              : 1.0,
                                          duration: const Duration(
                                            milliseconds: 300,
                                          ),
                                          curve: Curves.easeInOutCubic,
                                          child: Icon(
                                            Icons.bedtime_outlined,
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
                                  style: TextStyles.dmSans(
                                    fontSize: 13,
                                    color: _selectedRating > 0
                                        ? ColorTokens.primaryAccent
                                        : ColorTokens.textSecondary,
                                    height: 1.4,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 18),
                          Container(
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              color: ColorTokens.surface,
                              borderRadius: BorderRadius.circular(24),
                              border: Border.all(
                                color: ColorTokens.surfaceBorder,
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'What helped you wind down?',
                                  style: TextStyles.dmSans(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color: ColorTokens.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: _availableFactors.map((factor) {
                                    final isChecked = _selectedFactors.contains(
                                      factor,
                                    );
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
                                        duration: const Duration(
                                          milliseconds: 300,
                                        ),
                                        curve: Curves.easeInOutCubic,
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 8,
                                        ),
                                        decoration: BoxDecoration(
                                          color: isChecked
                                              ? ColorTokens.primaryAccent
                                                    .withValues(alpha: 0.15)
                                              : ColorTokens.surfaceSubtle,
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                          border: Border.all(
                                            color: isChecked
                                                ? ColorTokens.primaryAccent
                                                : ColorTokens.surfaceBorder,
                                          ),
                                        ),
                                        child: Text(
                                          factor,
                                          style: TextStyles.dmSans(
                                            fontSize: 13,
                                            fontWeight: isChecked
                                                ? FontWeight.w700
                                                : FontWeight.w500,
                                            height: 1.2,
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
                          const SizedBox(height: 24),
                          SizedBox(
                            height: 54,
                            child: ElevatedButton(
                              onPressed: _submitReflection,
                              child: const Text('Start My Day'),
                            ),
                          ),
                          const SizedBox(height: 8),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
