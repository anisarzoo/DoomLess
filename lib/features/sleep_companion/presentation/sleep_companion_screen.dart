import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:doomless/core/theme/color_tokens.dart';
import 'package:doomless/core/theme/dusk_canvas.dart';
import 'package:doomless/core/theme/editorial_widgets.dart';
import 'package:doomless/core/theme/text_styles.dart';
import 'package:doomless/features/sunset_engine/presentation/sunset_provider.dart';
import 'package:doomless/features/settings/data/preferences_repository.dart';
import 'package:doomless/core/database/doomless_database.dart';
import '../data/ambient_sound_service.dart';

/// Serene bedside companion with optical-serif clock, sacred-geometry SVG
/// breathing orb (4-7-8), offline soundscapes, and deduplicated sleep logging.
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
          begin: 0.86,
          end: 1.14,
        ).chain(CurveTween(curve: Curves.easeInOutCubic)),
        weight: 4,
      ),
      TweenSequenceItem(tween: ConstantTween<double>(1.14), weight: 7),
      TweenSequenceItem(
        tween: Tween<double>(
          begin: 1.14,
          end: 0.86,
        ).chain(CurveTween(curve: Curves.easeInOutCubic)),
        weight: 8,
      ),
    ]).animate(_breathingController);

    _opacityAnimation = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween<double>(
          begin: 0.25,
          end: 0.82,
        ).chain(CurveTween(curve: Curves.easeInOutCubic)),
        weight: 4,
      ),
      TweenSequenceItem(tween: ConstantTween<double>(0.82), weight: 7),
      TweenSequenceItem(
        tween: Tween<double>(
          begin: 0.82,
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

  String _getBreathingPhase() {
    final v = _breathingController.value;
    if (v < _inhaleEnd) return 'INHALE  ·  4';
    if (v < _holdEnd) return 'HOLD  ·  7';
    return 'EXHALE  ·  8';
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
    await _soundService.play(sound);
  }

  Future<void> _enterBedsideClock() async {
    HapticFeedback.mediumImpact();
    final prefs = ref.read(preferencesRepositoryProvider);
    final now = DateTime.now();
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
          backgroundColor: ColorTokens.backgroundDeep,
          body: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  _formatClock(_currentTime),
                  style: TextStyles.fraunces(
                    fontSize: 64,
                    fontWeight: FontWeight.w300,
                    tabular: true,
                    color: ColorTokens.primaryAccent.withValues(alpha: 0.16),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'TAP TO AWAKEN',
                  style: TextStyles.dmSans(
                    fontSize: 10,
                    letterSpacing: 2.2,
                    color: ColorTokens.textTertiary.withValues(alpha: 0.32),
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
      body: DuskCanvas(
        mood: DuskMood.sleep,
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 28),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: IntrinsicHeight(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Spacer(),
                        Text(
                          _formatClock(_currentTime),
                          style: TextStyles.fraunces(
                            fontSize: 68,
                            fontWeight: FontWeight.w300,
                            letterSpacing: -1.5,
                            tabular: true,
                            color: ColorTokens.champagne.withValues(
                              alpha: 0.92,
                            ),
                            height: 1.0,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Your sunset is complete. The night is quiet.',
                          style: TextStyles.dmSans(
                            fontSize: 14,
                            color: ColorTokens.textTertiary,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 28),
                        SizedBox(
                          width: 268,
                          height: 268,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              AnimatedBuilder(
                                animation: _auroraController,
                                builder: (context, child) {
                                  return Transform.rotate(
                                    angle:
                                        (_auroraController.value - 0.5) * 0.14,
                                    child: child,
                                  );
                                },
                                child: SvgPicture.asset(
                                  'assets/svg/sleep_horizon.svg',
                                  width: 268,
                                  height: 268,
                                ),
                              ),
                              AnimatedBuilder(
                                animation: _breathingController,
                                builder: (context, _) {
                                  return Stack(
                                    alignment: Alignment.center,
                                    children: [
                                      Opacity(
                                        opacity: _opacityAnimation.value * 0.45,
                                        child: Transform.scale(
                                          scale: _scaleAnimation.value * 1.24,
                                          child: Container(
                                            width: 152,
                                            height: 152,
                                            decoration: BoxDecoration(
                                              shape: BoxShape.circle,
                                              gradient: RadialGradient(
                                                colors: [
                                                  ColorTokens.primaryAccent
                                                      .withValues(alpha: 0.24),
                                                  Colors.transparent,
                                                ],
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
                                            width: 122,
                                            height: 122,
                                            decoration: BoxDecoration(
                                              shape: BoxShape.circle,
                                              gradient: RadialGradient(
                                                center: const Alignment(
                                                  -0.2,
                                                  -0.25,
                                                ),
                                                colors: [
                                                  ColorTokens.champagne
                                                      .withValues(alpha: 0.58),
                                                  ColorTokens.primaryAccent
                                                      .withValues(alpha: 0.28),
                                                  ColorTokens.secondaryAccent
                                                      .withValues(alpha: 0.08),
                                                ],
                                              ),
                                            ),
                                            child: Center(
                                              child: SvgPicture.asset(
                                                'assets/svg/brand_mark.svg',
                                                width: 44,
                                                height: 44,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        AnimatedBuilder(
                          animation: _breathingController,
                          builder: (context, _) {
                            return Text(
                              _getBreathingPhase(),
                              style: TextStyles.dmSans(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 2.2,
                                tabular: true,
                                color: ColorTokens.champagne.withValues(
                                  alpha: 0.85,
                                ),
                              ),
                            );
                          },
                        ),
                        const SizedBox(height: 30),
                        TonalSurface(
                          color: ColorTokens.surfaceSubtle,
                          radius: 22,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 8,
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
                                  behavior: HitTestBehavior.opaque,
                                  onTap: () => _selectSound(sound),
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 280),
                                    curve: Curves.easeInOutCubic,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 9,
                                    ),
                                    decoration: BoxDecoration(
                                      color: isSelected
                                          ? ColorTokens.primaryAccent
                                                .withValues(alpha: 0.14)
                                          : Colors.transparent,
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          _soundIcons[index],
                                          size: 16,
                                          color: isSelected
                                              ? ColorTokens.champagne
                                              : ColorTokens.textTertiary,
                                        ),
                                        if (isSelected) ...[
                                          const SizedBox(width: 7),
                                          Text(
                                            sound.label,
                                            style: TextStyles.dmSans(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w600,
                                              height: 1.1,
                                              color: ColorTokens.champagne,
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
                        const SizedBox(height: 28),
                        SizedBox(
                          width: double.infinity,
                          height: 54,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: ColorTokens.surfaceElevated,
                              foregroundColor: ColorTokens.champagne,
                            ),
                            onPressed: _enterBedsideClock,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(Icons.bedtime_outlined, size: 19),
                                const SizedBox(width: 10),
                                Text(
                                  'Enter Bedside Clock Mode',
                                  style: TextStyles.dmSans(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                    height: 1.1,
                                    color: ColorTokens.champagne,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextButton(
                          onPressed: () async {
                            await _soundService.stop();
                            await ref
                                .read(sunsetEngineProvider.notifier)
                                .skipTonight();
                          },
                          child: Text(
                            'Pause Tonight & Return',
                            style: TextStyles.dmSans(
                              color: ColorTokens.textTertiary,
                              fontSize: 13,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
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
