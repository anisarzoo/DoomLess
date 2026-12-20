import 'package:flutter/material.dart';
import 'color_tokens.dart';

/// Atmospheric mood preset for the full-bleed [DuskCanvas] backdrop.
enum DuskMood { evening, activeSunset, sleep, dawn }

/// Velvety multi-layered radial gradient backdrop eliminating flat dark screens.
class DuskCanvas extends StatelessWidget {
  const DuskCanvas({
    super.key,
    required this.child,
    this.mood = DuskMood.evening,
    this.intensity = 0.0,
  });

  final Widget child;
  final DuskMood mood;
  final double intensity;

  @override
  Widget build(BuildContext context) {
    final topColor = switch (mood) {
      DuskMood.dawn => const Color(0xFF2B2031),
      DuskMood.sleep => const Color(0xFF0D0D14),
      DuskMood.activeSunset => Color.lerp(
        const Color(0xFF171422),
        const Color(0xFF2B1C24),
        intensity.clamp(0.0, 1.0),
      )!,
      DuskMood.evening => const Color(0xFF161422),
    };

    final bloomColor = switch (mood) {
      DuskMood.dawn => ColorTokens.secondaryAccent.withValues(alpha: 0.16),
      DuskMood.sleep => ColorTokens.primaryAccent.withValues(alpha: 0.055),
      DuskMood.activeSunset => Color.lerp(
        ColorTokens.primaryAccent.withValues(alpha: 0.07),
        ColorTokens.secondaryAccent.withValues(alpha: 0.15),
        intensity.clamp(0.0, 1.0),
      )!,
      DuskMood.evening => ColorTokens.primaryAccent.withValues(alpha: 0.065),
    };

    final plumWash = switch (mood) {
      DuskMood.dawn => ColorTokens.primaryAccent.withValues(alpha: 0.08),
      DuskMood.sleep => ColorTokens.twilightPurple.withValues(alpha: 0.05),
      _ => ColorTokens.twilightPurple.withValues(alpha: 0.09),
    };

    return ColoredBox(
      color: ColorTokens.background,
      child: Stack(
        fit: StackFit.expand,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  topColor,
                  ColorTokens.background,
                  ColorTokens.backgroundDeep,
                ],
                stops: const [0.0, 0.55, 1.0],
              ),
            ),
          ),
          Positioned(
            top: -120,
            left: -80,
            right: -80,
            height: 440,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: const Alignment(0.0, -0.15),
                    radius: 0.85,
                    colors: [bloomColor, Colors.transparent],
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            bottom: -140,
            left: -60,
            right: -60,
            height: 360,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: Alignment.center,
                    radius: 0.9,
                    colors: [plumWash, Colors.transparent],
                  ),
                ),
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

