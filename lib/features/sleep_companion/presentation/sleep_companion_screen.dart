import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vibration/vibration.dart';
import 'package:doomless/features/settings/data/preferences_repository.dart';
import 'package:doomless/features/sunset_engine/presentation/sunset_provider.dart';

class SleepCompanionScreen extends ConsumerStatefulWidget {
  const SleepCompanionScreen({super.key});

  @override
  ConsumerState<SleepCompanionScreen> createState() => _SleepCompanionScreenState();
}

class _SleepCompanionScreenState extends ConsumerState<SleepCompanionScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scaleAnimation;
  late final Animation<double> _opacityAnimation;
  bool _hasVibratedForThisBreath = false;

  @override
  void initState() {
    super.initState();
    // Smooth 5 second inhale/exhale loop
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 5),
    )..repeat(reverse: true);
    
    _controller.addListener(_onAnimationTick);

    _scaleAnimation = Tween<double>(begin: 0.8, end: 1.2).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOutSine),
    );
    
    _opacityAnimation = Tween<double>(begin: 0.1, end: 0.4).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOutSine),
    );
  }

  void _onAnimationTick() {
    if (_controller.value > 0.95 && !_hasVibratedForThisBreath) {
      _hasVibratedForThisBreath = true;
      _triggerHeartbeat();
    } else if (_controller.value < 0.90 && _hasVibratedForThisBreath) {
      _hasVibratedForThisBreath = false;
    }
  }

  Future<void> _triggerHeartbeat() async {
    final hasVibrator = await Vibration.hasVibrator();
    if (hasVibrator == true) {
      final hasCustom = await Vibration.hasCustomVibrationsSupport();
      if (hasCustom == true) {
        // Organic double thump (lub-dub)
        Vibration.vibrate(pattern: [0, 40, 150, 50], intensities: [0, 30, 0, 60]);
      } else {
        Vibration.vibrate(pattern: [0, 40, 150, 50]);
      }
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_onAnimationTick);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black, // Darkest possible background
      body: SafeArea(
        child: Stack(
          children: [
            Center(
              child: AnimatedBuilder(
                animation: _controller,
                builder: (context, child) {
                  return Transform.scale(
                    scale: _scaleAnimation.value,
                    child: Opacity(
                      opacity: _opacityAnimation.value,
                      child: Container(
                        width: 250,
                        height: 250,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Theme.of(context).colorScheme.primary,
                          boxShadow: [
                            BoxShadow(
                              color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.5),
                              blurRadius: 50,
                              spreadRadius: 20,
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            Center(
              child: Text(
                'The day is done.\nIt\'s time to rest.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.displayMedium?.copyWith(
                  color: Colors.white70,
                  height: 1.5,
                ),
              ),
            ),
            Positioned(
              top: 16,
              right: 16,
              child: Opacity(
                opacity: 0.1, // Very faded to prevent distraction
                child: IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () async {
                    await ref.read(preferencesRepositoryProvider).clearBedtime();
                    ref.invalidate(sunsetEngineProvider);
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
