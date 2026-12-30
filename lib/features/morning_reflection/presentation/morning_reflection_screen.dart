import 'package:drift/drift.dart' hide Column;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:doomless/features/settings/data/preferences_repository.dart';
import 'package:doomless/features/home/presentation/dashboard_screen.dart';
import 'package:doomless/core/theme/color_tokens.dart';
import 'package:doomless/core/theme/dusk_canvas.dart';
import 'package:doomless/core/theme/editorial_widgets.dart';
import 'package:doomless/core/theme/text_styles.dart';
import 'package:doomless/core/database/doomless_database.dart';

/// Editorial dawn reflection screen featuring bespoke rising-sun SVG art.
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

  static const _helpfulFactors = [
    'Fell asleep fast',
    'Read a book',
    'Felt calm',
    'Screen-free room',
    'Woke refreshed',
  ];

  static const _disruptingFactors = [
    'Late caffeine',
    'Late meal',
    'Stressful day',
    'Screen in bed',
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
        Tween<Offset>(begin: const Offset(0, 0.04), end: Offset.zero).animate(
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
        if (log?.rating != null && log!.rating! > 0) {
          _selectedRating = log.rating!;
        }
        if (log?.factors != null && log!.factors!.trim().isNotEmpty) {
          _selectedFactors.addAll(
            log.factors!
                .split(',')
                .map((e) => e.trim())
                .where((e) => e.isNotEmpty),
          );
        }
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
        return 'Deeply restored — your mind rested peacefully.';
      case 4:
        return 'Great rest. Gentle wind-downs add up over time.';
      case 3:
        return 'Solid night. Every calm evening is worth it.';
      case 2:
      case 1:
        return "That's okay — every night is different. Tonight is a fresh start.";
      default:
        return 'Tap a moon to note how rested you feel';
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
      if (Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
      } else {
        Navigator.of(context).pushReplacement(
          PageRouteBuilder(
            pageBuilder: (_, _, _) => const DashboardScreen(),
            transitionsBuilder: (_, animation, _, child) =>
                FadeTransition(opacity: animation, child: child),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        backgroundColor: ColorTokens.background,
        body: Center(
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: ColorTokens.primaryAccent,
          ),
        ),
      );
    }

    final summaryText =
        _lastNightLog != null && _lastNightLog!.windDownDurationMinutes > 0
        ? 'Last night you gave your brain ${_lastNightLog!.windDownDurationMinutes} minutes of gentle wind-down before rest.'
        : 'A fresh morning — take a calm moment to note how rested you feel.';

    return Scaffold(
      backgroundColor: ColorTokens.background,
      body: DuskCanvas(
        mood: DuskMood.dawn,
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
                          const SizedBox(height: 8),
                          Center(
                            child: SvgPicture.asset(
                              'assets/svg/morning_dawn.svg',
                              width: 260,
                              height: 122,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Good Morning',
                            style: TextStyles.fraunces(
                              fontSize: 38,
                              fontWeight: FontWeight.w300,
                              letterSpacing: -0.9,
                              color: ColorTokens.champagne,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 8),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            child: Text(
                              summaryText,
                              style: TextStyles.dmSans(
                                fontSize: 15,
                                color: ColorTokens.textSecondary,
                                height: 1.5,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                          const SizedBox(height: 30),
                          TonalSurface(
                            radius: 26,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 22,
                            ),
                            child: Column(
                              children: [
                                const EyebrowLabel(
                                  'How rested do you feel?',
                                  padding: EdgeInsets.only(bottom: 16),
                                ),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: List.generate(5, (index) {
                                    final moonRating = index + 1;
                                    final isSelected =
                                        moonRating <= _selectedRating;
                                    return Semantics(
                                      button: true,
                                      selected: isSelected,
                                      label: 'Rest rating $moonRating of 5',
                                      child: GestureDetector(
                                        behavior: HitTestBehavior.opaque,
                                        onTap: () {
                                          HapticFeedback.selectionClick();
                                          setState(
                                            () => _selectedRating = moonRating,
                                          );
                                        },
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8.0,
                                            vertical: 4.0,
                                          ),
                                          child: AnimatedScale(
                                            scale: _selectedRating == moonRating
                                                ? 1.2
                                                : 1.0,
                                            duration: const Duration(
                                              milliseconds: 280,
                                            ),
                                            curve: Curves.easeInOutCubic,
                                            child: Icon(
                                              Icons.bedtime_outlined,
                                              size: 32,
                                              color: isSelected
                                                  ? ColorTokens.primaryAccent
                                                  : ColorTokens.textTertiary
                                                        .withValues(
                                                          alpha: 0.45,
                                                        ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    );
                                  }),
                                ),
                                const SizedBox(height: 14),
                                Text(
                                  _getRatingFeedback(),
                                  style: TextStyles.dmSans(
                                    fontSize: 13,
                                    color: _selectedRating > 0
                                        ? ColorTokens.champagne
                                        : ColorTokens.textTertiary,
                                    height: 1.4,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                          TonalSurface(
                            radius: 26,
                            padding: const EdgeInsets.all(22),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const EyebrowLabel(
                                  'What helped you wind down?',
                                  padding: EdgeInsets.only(bottom: 14),
                                ),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: _helpfulFactors
                                      .map(
                                        (factor) => _buildFactorChip(
                                          factor,
                                          accent: ColorTokens.primaryAccent,
                                        ),
                                      )
                                      .toList(),
                                ),
                                const SizedBox(height: 16),
                                const HairlineDivider(),
                                const SizedBox(height: 14),
                                const EyebrowLabel(
                                  'Anything get in the way?',
                                  padding: EdgeInsets.only(bottom: 14),
                                ),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: _disruptingFactors
                                      .map(
                                        (factor) => _buildFactorChip(
                                          factor,
                                          accent: ColorTokens.secondaryAccent,
                                        ),
                                      )
                                      .toList(),
                                ),
                              ],
                            ),
                          ),
                          const Spacer(),
                          const SizedBox(height: 28),
                          SizedBox(
                            height: 56,
                            child: ElevatedButton(
                              onPressed: _submitReflection,
                              child: const Text('Start My Day'),
                            ),
                          ),
                          const SizedBox(height: 10),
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

  Widget _buildFactorChip(String factor, {required Color accent}) {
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
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeInOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          color: isChecked
              ? accent.withValues(alpha: 0.16)
              : ColorTokens.surfaceSubtle,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Text(
          factor,
          style: TextStyles.dmSans(
            fontSize: 13,
            fontWeight: isChecked ? FontWeight.w600 : FontWeight.w400,
            height: 1.2,
            color: isChecked
                ? ColorTokens.champagne
                : ColorTokens.textSecondary,
          ),
        ),
      ),
    );
  }
}
