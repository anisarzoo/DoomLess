import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:doomless/core/theme/color_tokens.dart';
import 'package:doomless/core/theme/dusk_canvas.dart';
import 'package:doomless/core/theme/editorial_widgets.dart';
import 'package:doomless/core/theme/text_styles.dart';
import 'package:doomless/core/widgets/doomless_owl.dart';
import 'package:doomless/features/sunset_engine/presentation/sunset_provider.dart';
import 'package:doomless/features/settings/data/preferences_repository.dart';
import 'package:doomless/core/database/doomless_database.dart';
import 'package:doomless/platform/android/accessibility_channel.dart';
import '../data/ambient_sound_service.dart';

/// Serene bedside companion with optical-serif clock, OLED burn-in drift,
/// 4-7-8 breathing orb with optional haptic cues, multi-layer soundscape
/// mixer, volume slider, fade-out sleep timer, and deduplicated sleep logging.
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
  Timer? _countdownUiTimer;
  DateTime _currentTime = DateTime.now();
  bool _isPitchBlackMode = false;
  late final AmbientSoundService _soundService;
  int _lastBreathPhase = -1;
  int _driftStep = 0;

  // 4-7-8 breathing cycle: 4s inhale + 7s hold + 8s exhale = 19s total
  static const int _breathingTotalSeconds = 19;
  static const double _inhaleEnd = 4.0 / _breathingTotalSeconds;
  static const double _holdEnd = 11.0 / _breathingTotalSeconds;

  static const _timerChoices = [0, 15, 30, 45, 60];
  static const _driftOffsets = [
    Offset(0, 0),
    Offset(0.03, -0.04),
    Offset(-0.035, 0.03),
    Offset(0.025, 0.045),
    Offset(-0.025, -0.035),
  ];

  @override
  void initState() {
    super.initState();
    _soundService = ref.read(ambientSoundServiceProvider);
    _soundService.onTimerExpired = () {
      if (mounted) setState(() {});
    };

    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      final now = DateTime.now();
      final nextDrift = now.minute % _driftOffsets.length;
      setState(() {
        _currentTime = now;
        _driftStep = nextDrift;
      });
    });

    _auroraController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 12),
    );

    _breathingController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: _breathingTotalSeconds),
    )..addListener(_onBreathTick);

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

  void _onBreathTick() {
    if (!mounted) return;
    final prefs = ref.read(preferencesRepositoryProvider);
    if (!prefs.isBreathingHapticsEnabled || _isPitchBlackMode) return;
    final phase = _currentBreathPhaseIndex();
    if (phase != _lastBreathPhase) {
      _lastBreathPhase = phase;
      if (phase == 0) {
        HapticFeedback.lightImpact();
      } else if (phase == 1) {
        HapticFeedback.selectionClick();
      } else {
        HapticFeedback.lightImpact();
      }
    }
  }

  int _currentBreathPhaseIndex() {
    final v = _breathingController.value;
    if (v < _inhaleEnd) return 0;
    if (v < _holdEnd) return 1;
    return 2;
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
    _countdownUiTimer?.cancel();
    _soundService.onTimerExpired = null;
    _auroraController.dispose();
    _breathingController.dispose();
    _soundService.stopAll();
    AccessibilityChannel.setKeepScreenOn(false);
    super.dispose();
  }

  String _getBreathingPhase() {
    switch (_currentBreathPhaseIndex()) {
      case 0:
        return 'INHALE  ·  4';
      case 1:
        return 'HOLD  ·  7';
      default:
        return 'EXHALE  ·  8';
    }
  }

  String _formatClock(DateTime time) {
    final hour = time.hour > 12
        ? time.hour - 12
        : (time.hour == 0 ? 12 : time.hour);
    final minute = time.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  String _formatRemaining(int seconds) {
    final m = seconds ~/ 60;
    final s = seconds % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  String _windowKeyFor(DateTime now) =>
      '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

  Future<void> _toggleSound(AmbientSound sound) async {
    HapticFeedback.selectionClick();
    await _soundService.toggle(sound);
    if (mounted) setState(() {});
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
      AccessibilityChannel.setKeepScreenOn(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final prefs = ref.watch(preferencesRepositoryProvider);
    final hapticsOn = prefs.isBreathingHapticsEnabled;
    final activeSounds = _soundService.activeSounds;
    final timerLeft = _soundService.remainingSeconds;

    if (_isPitchBlackMode) {
      return Semantics(
        button: true,
        label: 'Bedside clock mode. Tap to awaken screen.',
        child: GestureDetector(
          onTap: () {
            HapticFeedback.lightImpact();
            AccessibilityChannel.setKeepScreenOn(false);
            setState(() => _isPitchBlackMode = false);
          },
          child: Scaffold(
            backgroundColor: ColorTokens.backgroundDeep,
            body: Center(
              child: AnimatedSlide(
                duration: const Duration(milliseconds: 900),
                curve: Curves.easeInOutCubic,
                offset: _driftOffsets[_driftStep],
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _formatClock(_currentTime),
                      style: TextStyles.fraunces(
                        fontSize: 64,
                        fontWeight: FontWeight.w300,
                        tabular: true,
                        color: ColorTokens.primaryAccent.withValues(
                          alpha: 0.16,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      timerLeft > 0
                          ? 'AUDIO FADE IN ${_formatRemaining(timerLeft)}'
                          : 'TAP TO AWAKEN',
                      style: TextStyles.dmSans(
                        fontSize: 10,
                        letterSpacing: 2.2,
                        tabular: true,
                        color: ColorTokens.textTertiary.withValues(alpha: 0.34),
                      ),
                    ),
                  ],
                ),
              ),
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
                padding: const EdgeInsets.symmetric(horizontal: 24),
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
                            fontSize: 64,
                            fontWeight: FontWeight.w300,
                            letterSpacing: -1.5,
                            tabular: true,
                            color: ColorTokens.champagne.withValues(
                              alpha: 0.92,
                            ),
                            height: 1.0,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Your sunset is complete. The night is quiet.',
                          style: TextStyles.dmSans(
                            fontSize: 14,
                            color: ColorTokens.textTertiary,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 20),
                        Semantics(
                          label: '4-7-8 guided breathing orb',
                          child: SizedBox(
                            width: 240,
                            height: 240,
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                AnimatedBuilder(
                                  animation: _auroraController,
                                  builder: (context, child) {
                                    return Transform.rotate(
                                      angle:
                                          (_auroraController.value - 0.5) *
                                          0.14,
                                      child: child,
                                    );
                                  },
                                  child: SvgPicture.asset(
                                    'assets/svg/sleep_horizon.svg',
                                    width: 240,
                                    height: 240,
                                  ),
                                ),
                                AnimatedBuilder(
                                  animation: _breathingController,
                                  builder: (context, _) {
                                    return Stack(
                                      alignment: Alignment.center,
                                      children: [
                                        Opacity(
                                          opacity:
                                              _opacityAnimation.value * 0.45,
                                          child: Transform.scale(
                                            scale: _scaleAnimation.value * 1.24,
                                            child: Container(
                                              width: 140,
                                              height: 140,
                                              decoration: BoxDecoration(
                                                shape: BoxShape.circle,
                                                gradient: RadialGradient(
                                                  colors: [
                                                    ColorTokens.primaryAccent
                                                        .withValues(
                                                          alpha: 0.24,
                                                        ),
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
                                              width: 112,
                                              height: 112,
                                              decoration: BoxDecoration(
                                                shape: BoxShape.circle,
                                                gradient: RadialGradient(
                                                  center: const Alignment(
                                                    -0.2,
                                                    -0.25,
                                                  ),
                                                  colors: [
                                                    ColorTokens.champagne
                                                        .withValues(
                                                          alpha: 0.58,
                                                        ),
                                                    ColorTokens.primaryAccent
                                                        .withValues(
                                                          alpha: 0.28,
                                                        ),
                                                    ColorTokens.secondaryAccent
                                                        .withValues(
                                                          alpha: 0.08,
                                                        ),
                                                  ],
                                                ),
                                              ),
                                              child: const Center(
                                                child: DoomLessOwl(
                                                  mood: OwlMood.sleeping,
                                                  size: 62,
                                                  animate: false,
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
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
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
                            const SizedBox(width: 10),
                            Semantics(
                              button: true,
                              toggled: hapticsOn,
                              label: 'Breathing haptic guidance',
                              child: GestureDetector(
                                onTap: () async {
                                  HapticFeedback.selectionClick();
                                  await ref
                                      .read(preferencesRepositoryProvider)
                                      .setBreathingHapticsEnabled(!hapticsOn);
                                  ref
                                      .read(
                                        preferencesRevisionProvider.notifier,
                                      )
                                      .bump();
                                },
                                child: Container(
                                  padding: const EdgeInsets.all(6),
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: hapticsOn
                                        ? ColorTokens.primaryAccent.withValues(
                                            alpha: 0.14,
                                          )
                                        : ColorTokens.surfaceSubtle,
                                  ),
                                  child: Icon(
                                    Icons.vibration_outlined,
                                    size: 14,
                                    color: hapticsOn
                                        ? ColorTokens.champagne
                                        : ColorTokens.textTertiary,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 22),
                        // Multi-layer soundscape mixer + volume + sleep timer
                        TonalSurface(
                          color: ColorTokens.surfaceSubtle,
                          radius: 24,
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            children: [
                              const EyebrowLabel(
                                'Blend Soundscapes',
                                padding: EdgeInsets.only(bottom: 12),
                              ),
                              Row(
                                children: AmbientSound.values.map((sound) {
                                  final isOn = activeSounds.contains(sound);
                                  final isLast =
                                      sound == AmbientSound.values.last;
                                  return Expanded(
                                    child: Padding(
                                      padding: EdgeInsets.only(
                                        right: isLast ? 0 : 8,
                                      ),
                                      child: GestureDetector(
                                        behavior: HitTestBehavior.opaque,
                                        onTap: () => _toggleSound(sound),
                                        child: AnimatedContainer(
                                          duration: const Duration(
                                            milliseconds: 260,
                                          ),
                                          curve: Curves.easeInOutCubic,
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 6,
                                            vertical: 11,
                                          ),
                                          decoration: BoxDecoration(
                                            color: isOn
                                                ? ColorTokens.primaryAccent
                                                      .withValues(alpha: 0.16)
                                                : ColorTokens.surface,
                                            borderRadius: BorderRadius.circular(
                                              16,
                                            ),
                                          ),
                                          child: Column(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              SvgPicture.asset(
                                                sound.iconPath,
                                                width: 18,
                                                height: 18,
                                                colorFilter: ColorFilter.mode(
                                                  isOn
                                                      ? ColorTokens.champagne
                                                      : ColorTokens
                                                            .textTertiary,
                                                  BlendMode.srcIn,
                                                ),
                                              ),
                                              const SizedBox(height: 6),
                                              Text(
                                                sound.label,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyles.dmSans(
                                                  fontSize: 11.5,
                                                  fontWeight: isOn
                                                      ? FontWeight.w600
                                                      : FontWeight.w400,
                                                  height: 1.1,
                                                  color: isOn
                                                      ? ColorTokens.champagne
                                                      : ColorTokens
                                                            .textSecondary,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  );
                                }).toList(),
                              ),
                              if (activeSounds.isNotEmpty) ...[
                                const SizedBox(height: 14),
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.volume_down_outlined,
                                      size: 16,
                                      color: ColorTokens.textTertiary,
                                    ),
                                    Expanded(
                                      child: Slider(
                                        value: _soundService.masterVolume,
                                        min: 0.0,
                                        max: 1.0,
                                        onChanged: (val) async {
                                          await _soundService.setMasterVolume(
                                            val,
                                          );
                                          if (mounted) setState(() {});
                                        },
                                      ),
                                    ),
                                    Text(
                                      '${(_soundService.masterVolume * 100).round()}%',
                                      style: TextStyles.dmSans(
                                        fontSize: 11,
                                        tabular: true,
                                        color: ColorTokens.textTertiary,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Row(
                                  children: [
                                    Text(
                                      timerLeft > 0
                                          ? 'FADE IN ${_formatRemaining(timerLeft)}'
                                          : 'SLEEP TIMER',
                                      style: TextStyles.dmSans(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w600,
                                        letterSpacing: 1.3,
                                        tabular: true,
                                        color: timerLeft > 0
                                            ? ColorTokens.primaryAccent
                                            : ColorTokens.textTertiary,
                                      ),
                                    ),
                                    const Spacer(),
                                    Wrap(
                                      spacing: 4,
                                      children: _timerChoices.map((mins) {
                                        final selected =
                                            _soundService.timerMinutes == mins;
                                        return GestureDetector(
                                          onTap: () {
                                            HapticFeedback.selectionClick();
                                            _soundService.setSleepTimerMinutes(
                                              mins,
                                            );
                                            setState(() {});
                                          },
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                              vertical: 4,
                                            ),
                                            decoration: BoxDecoration(
                                              color: selected
                                                  ? ColorTokens.primaryAccent
                                                  : ColorTokens.surface,
                                              borderRadius:
                                                  BorderRadius.circular(10),
                                            ),
                                            child: Text(
                                              mins == 0 ? 'Off' : '${mins}m',
                                              style: TextStyles.dmSans(
                                                fontSize: 10,
                                                fontWeight: FontWeight.w600,
                                                tabular: true,
                                                height: 1.2,
                                                color: selected
                                                    ? ColorTokens.background
                                                    : ColorTokens.textSecondary,
                                              ),
                                            ),
                                          ),
                                        );
                                      }).toList(),
                                    ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                        const Spacer(),
                        const SizedBox(height: 20),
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
                            await _soundService.stopAll();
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
