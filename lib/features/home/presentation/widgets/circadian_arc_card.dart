import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:doomless/core/theme/color_tokens.dart';
import 'package:doomless/core/theme/text_styles.dart';
import 'package:doomless/core/widgets/doomless_owl.dart';

/// Architectural horological twilight dial replacing the legacy bordered card.
class CircadianArcCard extends StatelessWidget {
  const CircadianArcCard({
    super.key,
    required this.progress,
    required this.timeString,
    required this.glowAnimation,
    required this.phaseTitle,
    required this.phaseSubtitle,
    this.isSnoozed = false,
    this.isSkipped = false,
    this.countdownLabel,
    this.mindfulPrompt = '',
    this.onTap,
    this.onEditBedtime,
  });

  final double progress;
  final String timeString;
  final Animation<double> glowAnimation;
  final String phaseTitle;
  final String phaseSubtitle;
  final bool isSnoozed;
  final bool isSkipped;
  final String? countdownLabel;
  final String mindfulPrompt;
  final VoidCallback? onTap;
  final VoidCallback? onEditBedtime;

  @override
  Widget build(BuildContext context) {
    final isActive = progress > 0.0;
    return Column(
      children: [
        Semantics(
          button: onTap != null,
          label: isActive
              ? 'Sunset progress ${(progress * 100).round()} percent, $phaseTitle. Tap for live parameters.'
              : 'Target bedtime $timeString. Tap for live parameters.',
          child: GestureDetector(
            onTap: onTap,
            child: SizedBox(
              width: 268,
              height: 268,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // Soft ambient glow wash behind the dial (no hard card box)
                  AnimatedBuilder(
                    animation: glowAnimation,
                    builder: (context, _) {
                      final pulse = 0.06 + (glowAnimation.value * 0.055);
                      return Container(
                        width: 224,
                        height: 224,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(
                            colors: [
                              (isActive
                                      ? ColorTokens.secondaryAccent
                                      : ColorTokens.primaryAccent)
                                  .withValues(
                                    alpha: pulse * (isActive ? 1.5 : 1.0),
                                  ),
                              Colors.transparent,
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                  AnimatedBuilder(
                    animation: glowAnimation,
                    builder: (context, _) {
                      return CustomPaint(
                        size: const Size(268, 268),
                        painter: _HorizonDialPainter(
                          progress: progress,
                          glow: glowAnimation.value,
                        ),
                      );
                    },
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 40),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        DoomLessOwl(
                          mood: OwlMood.fromProgress(
                            progress,
                            isSnoozed: isSnoozed,
                            isSkipped: isSkipped,
                          ),
                          size: 46,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          phaseTitle.toUpperCase(),
                          style: TextStyles.dmSans(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 1.8,
                            height: 1.2,
                            color: isActive
                                ? ColorTokens.primaryAccent
                                : ColorTokens.textTertiary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          isActive
                              ? '${(progress * 100).toInt()}%'
                              : timeString,
                          style: TextStyles.fraunces(
                            fontSize: isActive ? 48 : 34,
                            fontWeight: FontWeight.w300,
                            letterSpacing: -1.0,
                            height: 1.05,
                            color: ColorTokens.champagne,
                            tabular: true,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          isActive ? 'WIND-DOWN' : 'TARGET BEDTIME',
                          style: TextStyles.dmSans(
                            fontSize: 10,
                            fontWeight: FontWeight.w500,
                            letterSpacing: 2.0,
                            height: 1.2,
                            color: ColorTokens.textTertiary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        if (!isActive && onEditBedtime != null) ...[
          GestureDetector(
            onTap: onEditBedtime,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: ColorTokens.primaryAccent.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(16),
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (countdownLabel != null &&
                        countdownLabel!.isNotEmpty) ...[
                      Text(
                        countdownLabel!,
                        style: TextStyles.dmSans(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: ColorTokens.champagne,
                          tabular: true,
                          height: 1.2,
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 7),
                        child: Text(
                          '·',
                          style: TextStyles.dmSans(
                            fontSize: 12,
                            color: ColorTokens.textTertiary,
                          ),
                        ),
                      ),
                    ],
                    Text(
                      'Edit time',
                      style: TextStyles.dmSans(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: ColorTokens.primaryAccent,
                        height: 1.2,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
        ] else if (countdownLabel != null && countdownLabel!.isNotEmpty) ...[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(
              color: ColorTokens.primaryAccent.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(
              countdownLabel!,
              style: TextStyles.dmSans(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: ColorTokens.champagne,
                tabular: true,
                height: 1.2,
              ),
            ),
          ),
          const SizedBox(height: 10),
        ],
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text(
            phaseSubtitle,
            style: TextStyles.dmSans(
              fontSize: 14,
              color: ColorTokens.textSecondary,
              height: 1.55,
            ),
            textAlign: TextAlign.center,
          ),
        ),
        if (mindfulPrompt.isNotEmpty) ...[
          const SizedBox(height: 16),
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 8),
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              color: ColorTokens.primaryAccent.withValues(alpha: 0.065),
            ),
            child: Text(
              mindfulPrompt,
              style: TextStyles.fraunces(
                fontSize: 15,
                fontWeight: FontWeight.w300,
                height: 1.45,
                color: ColorTokens.champagne.withValues(alpha: 0.9),
              ),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ],
    );
  }
}

class _HorizonDialPainter extends CustomPainter {
  _HorizonDialPainter({required this.progress, required this.glow});

  final double progress;
  final double glow;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final outerTickR = (size.width / 2) - 4;
    final innerTickR = outerTickR - 6;
    final trackR = (size.width / 2) - 24;
    const startAngle = -math.pi / 2;

    // 60 fine horological dial ticks
    const tickCount = 60;
    final activeTicks = (progress.clamp(0.0, 1.0) * tickCount).round();
    for (int i = 0; i < tickCount; i++) {
      final isMajor = i % 5 == 0;
      final angle = startAngle + (i / tickCount) * math.pi * 2;
      final cosA = math.cos(angle);
      final sinA = math.sin(angle);
      final r1 = isMajor ? innerTickR - 4 : innerTickR;
      final p1 = Offset(center.dx + cosA * r1, center.dy + sinA * r1);
      final p2 = Offset(
        center.dx + cosA * outerTickR,
        center.dy + sinA * outerTickR,
      );

      final isLit = progress > 0 && i <= activeTicks;
      final paint = Paint()
        ..color = isLit
            ? ColorTokens.primaryAccent.withValues(alpha: isMajor ? 0.78 : 0.42)
            : ColorTokens.textPrimary.withValues(alpha: isMajor ? 0.16 : 0.065)
        ..strokeWidth = isMajor ? 1.4 : 0.9
        ..strokeCap = StrokeCap.round;

      canvas.drawLine(p1, p2, paint);
    }

    // Whisper-thin recessed track circle
    final trackPaint = Paint()
      ..color = ColorTokens.textPrimary.withValues(alpha: 0.06)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0;
    canvas.drawCircle(center, trackR, trackPaint);

    // Subtle secondary inner hairline circle
    final innerHairline = Paint()
      ..color = ColorTokens.textPrimary.withValues(alpha: 0.04)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8;
    canvas.drawCircle(center, trackR - 18, innerHairline);

    final sweepProgress = progress > 0 ? progress.clamp(0.02, 1.0) : 0.08;
    final activeSweep = sweepProgress * 2 * math.pi;

    // Soft feathered aura arc
    final auraPaint = Paint()
      ..color =
          (progress > 0
                  ? ColorTokens.secondaryAccent
                  : ColorTokens.primaryAccent)
              .withValues(alpha: (progress > 0 ? 0.20 : 0.10) + glow * 0.06)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 10.0
      ..strokeCap = StrokeCap.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7);

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: trackR),
      startAngle,
      activeSweep,
      false,
      auraPaint,
    );

    // Sculptural dusk gradient progress arc
    final arcPaint = Paint()
      ..shader = const SweepGradient(
        startAngle: 0.0,
        endAngle: math.pi * 2,
        colors: [
          ColorTokens.secondaryAccent,
          ColorTokens.primaryAccent,
          ColorTokens.champagne,
          ColorTokens.secondaryAccent,
        ],
        transform: GradientRotation(startAngle),
      ).createShader(Rect.fromCircle(center: center, radius: trackR))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: trackR),
      startAngle,
      activeSweep,
      false,
      arcPaint,
    );

    // Tiny luminous orbiting sun bead at arc tip
    final tipAngle = startAngle + activeSweep;
    final tip = Offset(
      center.dx + math.cos(tipAngle) * trackR,
      center.dy + math.sin(tipAngle) * trackR,
    );
    canvas.drawCircle(
      tip,
      9 + glow * 2,
      Paint()
        ..color = ColorTokens.primaryAccent.withValues(alpha: 0.22 + glow * 0.1)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );
    canvas.drawCircle(tip, 4.2, Paint()..color = ColorTokens.champagne);
  }

  @override
  bool shouldRepaint(covariant _HorizonDialPainter oldDelegate) {
    return oldDelegate.progress != progress || oldDelegate.glow != glow;
  }
}
