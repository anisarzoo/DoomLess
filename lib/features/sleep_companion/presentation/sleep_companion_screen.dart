import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:doomless/core/theme/color_tokens.dart';
import 'package:doomless/core/theme/text_styles.dart';
import 'package:doomless/features/sunset_engine/presentation/sunset_provider.dart';
import 'package:doomless/features/settings/data/preferences_repository.dart';
import 'package:doomless/core/database/doomless_database.dart';
import '../data/ambient_sound_service.dart';

/// Bedside ambient companion screen with 4-7-8 breathing orb, offline looping
/// soundscapes, pitch-dim bedside clock mode, and deduplicated sleep logging.
class SleepCompanionScreen extends ConsumerStatefulWidget {
  const SleepCompanionScreen({super.key});

  @override
  ConsumerState<SleepCompanionScreen> createState() =>
      _SleepCompanionScreenState();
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
  AmbientSound _selectedSound = AmbientSound.off;
  late final AmbientSoundService _soundService;

  static const _soundIcons = [
    Icons.volume_off_outlined,
    Icons.water_drop_outlined,
    Icons.air_outlined,
    Icons.local_fire_department_outlined,
  ];

  // 4-7-8 breathing cycle: 4s inhale + 7s hold + 8s exhale = 19s total
  static const int _breathingTotalSeconds = 19;
  static const double _inhaleEnd = 4.0 / _breathingTotalSeconds;
  static const double _holdEnd = 11.0 / _breathingTotalSeconds;

  @override
  void initState() {
    super.initState();
    _soundService = ref.read(ambientSoundServiceProvider);
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        setState(() => _currentTime = DateTime.now());
      }
    });

    _auroraController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 12),
    );

    _breathingController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: _breathingTotalSeconds),
    );

    _scaleAnimation = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween<double>(
          begin: 0.88,
          end: 1.15,
        ).chain(CurveTween(curve: Curves.easeInOutCubic)),
        weight: 4,
      ),
      TweenSequenceItem(tween: ConstantTween<double>(1.15), weight: 7),
      TweenSequenceItem(
        tween: Tween<double>(
          begin: 1.15,
          end: 0.88,
        ).chain(CurveTween(curve: Curves.easeInOutCubic)),
        weight: 8,
      ),
    ]).animate(_breathingController);

    _opacityAnimation = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween<double>(
          begin: 0.25,
          end: 0.78,
        ).chain(CurveTween(curve: Curves.easeInOutCubic)),
        weight: 4,
      ),
      TweenSequenceItem(tween: ConstantTween<double>(0.78), weight: 7),
      TweenSequenceItem(
        tween: Tween<double>(
          begin: 0.78,
          end: 0.25,
        ).chain(CurveTween(curve: Curves.easeInOutCubic)),
        weight: 8,
      ),
    ]).animate(_breathingController);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (reduceMotion) {
      _breathingController.stop();
      _auroraController.stop();
    } else {
      if (!_breathingController.isAnimating) {
        _breathingController.repeat();
      }
      if (!_auroraController.isAnimating) {
        _auroraController.repeat(reverse: true);
      }
    }
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    _auroraController.dispose();
    _breathingController.dispose();
    _soundService.stop();
    super.dispose();
  }

  String _getBreathingText() {
    final v = _breathingController.value;
    if (v < _inhaleEnd) return 'Inhale gently... (4s)';
    if (v < _holdEnd) return 'Hold peacefully... (7s)';
    return 'Exhale slowly... (8s)';
  }

  String _formatClock(DateTime time) {
    final hour = time.hour > 12
        ? time.hour - 12
        : (time.hour == 0 ? 12 : time.hour);
    final minute = time.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  String _windowKeyFor(DateTime now) =>
      '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

  Future<void> _selectSound(AmbientSound sound) async {
    HapticFeedback.selectionClick();
    setState(() => _selectedSound = sound);
    await ref.read(ambientSoundServiceProvider).play(sound);
  }

  Future<void> _enterBedsideClock() async {
    HapticFeedback.mediumImpact();
    final prefs = ref.read(preferencesRepositoryProvider);
    final now = DateTime.now();
    // Deduplicate: log at most one wind-down session per evening window.
    final windowKey = _windowKeyFor(now);
    if (prefs.lastLoggedWindowKey != windowKey) {
      final elapsedMinutes = ref
          .read(sunsetEngineProvider.notifier)
          .elapsedWindDownMinutes();
      final db = ref.read(doomlessDatabaseProvider);
      await db.insertSleepLog(
        SleepLogsCompanion.insert(
          date: now,
          windDownDurationMinutes: elapsedMinutes,
          success: true,
        ),
      );
      await prefs.setLastLoggedWindowKey(windowKey);
      await prefs.clearActiveSessionStart();
    }

    if (mounted) {
      setState(() => _isPitchBlackMode = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isPitchBlackMode) {
      return GestureDetector(
        onTap: () {
          HapticFeedback.lightImpact();
          setState(() => _isPitchBlackMode = false);
        },
        child: Scaffold(
          backgroundColor: ColorTokens.background,
          body: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  _formatClock(_currentTime),
                  style: TextStyles.fraunces(
                    fontSize: 48,
                    fontWeight: FontWeight.w300,
                    color: ColorTokens.primaryAccent.withValues(alpha: 0.15),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Tap screen to awaken bedside glow',
                  style: TextStyles.dmSans(
                    fontSize: 12,
                    color: ColorTokens.textTertiary.withValues(alpha: 0.35),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: ColorTokens.background,
      body: Stack(
        children: [
          AnimatedBuilder(
            animation: _auroraController,
            builder: (context, _) {
              return Positioned(
                top: -80 + (_auroraController.value * 40),
                left: -60 + (_auroraController.value * 30),
                child: Container(
                  width: 340,
                  height: 340,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        ColorTokens.primaryAccent.withValues(alpha: 0.09),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 24.0),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight,
                    ),
                    child: IntrinsicHeight(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Spacer(),
                          Text(
                            _formatClock(_currentTime),
                            style: TextStyles.fraunces(
                              fontSize: 56,
                              fontWeight: FontWeight.w300,
                              color: ColorTokens.textPrimary.withValues(
                                alpha: 0.9,
                              ),
                              letterSpacing: 1.5,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Your sunset is complete. The night is quiet.',
                            style: TextStyles.dmSans(
                              fontSize: 15,
                              color: ColorTokens.textSecondary,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 32),
                          AnimatedBuilder(
                            animation: _breathingController,
                            builder: (context, _) {
                              return SizedBox(
                                width: 220,
                                height: 220,
                                child: Stack(
                                  alignment: Alignment.center,
                                  children: [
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
                                              color: ColorTokens.primaryAccent
                                                  .withValues(alpha: 0.35),
                                              width: 1.5,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                    Opacity(
                                      opacity: _opacityAnimation.value,
                                      child: Transform.scale(
                                        scale: _scaleAnimation.value,
                                        child: Container(
                                          width: 140,
                                          height: 140,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            color: ColorTokens.primaryAccent
                                                .withValues(alpha: 0.15),
                                            border: Border.all(
                                              color: ColorTokens.primaryAccent,
                                              width: 2,
                                            ),
                                            boxShadow: [
                                              BoxShadow(
                                                color: ColorTokens.primaryAccent
                                                    .withValues(alpha: 0.2),
                                                blurRadius: 30,
                                                spreadRadius: 4,
                                              ),
                                            ],
                                          ),
                                          child: Center(
                                            child: Icon(
                                              Icons.bedtime_outlined,
                                              color: ColorTokens.primaryAccent
                                                  .withValues(alpha: 0.85),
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
                          const SizedBox(height: 24),
                          AnimatedBuilder(
                            animation: _breathingController,
                            builder: (context, _) {
                              return Text(
                                _getBreathingText(),
                                style: TextStyles.fraunces(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w400,
                                  color: ColorTokens.textPrimary.withValues(
                                    alpha: 0.85,
                                  ),
                                ),
                              );
                            },
                          ),
                          const SizedBox(height: 28),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: ColorTokens.surface,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: ColorTokens.surfaceBorder,
                              ),
                            ),
                            child: Wrap(
                              alignment: WrapAlignment.center,
                              spacing: 4,
                              runSpacing: 4,
                              children: List.generate(
                                AmbientSound.values.length,
                                (index) {
                                  final sound = AmbientSound.values[index];
                                  final isSelected = _selectedSound == sound;
                                  return GestureDetector(
                                    onTap: () => _selectSound(sound),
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
                                        color: isSelected
                                            ? ColorTokens.primaryAccent
                                                  .withValues(alpha: 0.15)
                                            : Colors.transparent,
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            _soundIcons[index],
                                            size: 16,
                                            color: isSelected
                                                ? ColorTokens.primaryAccent
                                                : ColorTokens.textSecondary,
                                          ),
                                          if (isSelected) ...[
                                            const SizedBox(width: 6),
                                            Text(
                                              sound.label,
                                              style: TextStyles.dmSans(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w700,
                                                height: 1.2,
                                                color:
                                                    ColorTokens.primaryAccent,
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),
                          const Spacer(),
                          const SizedBox(height: 24),
                          SizedBox(
                            width: double.infinity,
                            height: 56,
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: ColorTokens.surface,
                                foregroundColor: ColorTokens.primaryAccent,
                                side: const BorderSide(
                                  color: ColorTokens.surfaceBorder,
                                  width: 1,
                                ),
                              ),
                              onPressed: _enterBedsideClock,
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(Icons.bedtime_outlined, size: 20),
                                  const SizedBox(width: 10),
                                  Text(
                                    'Enter Bedside Clock Mode',
                                    style: TextStyles.dmSans(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                      height: 1.2,
                                      color: ColorTokens.primaryAccent,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextButton(
                            onPressed: () async {
                              await ref
                                  .read(ambientSoundServiceProvider)
                                  .stop();
                              await ref
                                  .read(sunsetEngineProvider.notifier)
                                  .skipTonight();
                            },
                            child: Text(
                              'Pause Tonight & Return',
                              style: TextStyles.dmSans(
                                color: ColorTokens.textSecondary.withValues(
                                  alpha: 0.7,
                                ),
                                fontSize: 14,
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
