import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:doomless/core/theme/color_tokens.dart';
import 'package:doomless/core/theme/text_styles.dart';

/// Displays the circular twilight progress arc, phase label, and optional
/// cognitive mindfulness nudge.
class CircadianArcCard extends StatelessWidget {
  const CircadianArcCard({
    super.key,
    required this.progress,
    required this.timeString,
    required this.glowAnimation,
    required this.phaseTitle,
    required this.phaseSubtitle,
    this.mindfulPrompt = '',
  });

  final double progress;
  final String timeString;
  final Animation<double> glowAnimation;
  final String phaseTitle;
  final String phaseSubtitle;
  final String mindfulPrompt;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 20),
      decoration: BoxDecoration(
        color: ColorTokens.surface,
        borderRadius: BorderRadius.circular(32),
        border: Border.all(color: ColorTokens.surfaceBorder, width: 1.2),
        boxShadow: [
          BoxShadow(
            color:
                (progress > 0
                        ? ColorTokens.secondaryAccent
                        : ColorTokens.primaryAccent)
                    .withValues(alpha: 0.05),
            blurRadius: 32,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        children: [
          SizedBox(
            width: 210,
            height: 210,
            child: Stack(
              alignment: Alignment.center,
              children: [
                AnimatedBuilder(
                  animation: glowAnimation,
                  builder: (context, _) {
                    return CustomPaint(
                      size: const Size(210, 210),
                      painter: _CircadianArcPainter(
                        progress: progress,
                        glow: glowAnimation.value,
                      ),
                    );
                  },
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      progress > 0
                          ? '${(progress * 100).toInt()}%'
                          : timeString,
                      style: TextStyles.fraunces(
                        fontSize: progress > 0 ? 42 : 28,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      progress > 0 ? 'WIND-DOWN' : 'TARGET BEDTIME',
                      style: TextStyles.dmSans(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.2,
                        height: 1.2,
                        color: progress > 0
                            ? ColorTokens.primaryAccent
                            : ColorTokens.textSecondary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              color: ColorTokens.surfaceSubtle,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: ColorTokens.surfaceBorder),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: progress > 0
                        ? ColorTokens.primaryAccent
                        : ColorTokens.success,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  phaseTitle.toUpperCase(),
                  style: TextStyles.dmSans(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.0,
                    height: 1.2,
                    color: ColorTokens.textPrimary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Text(
            phaseSubtitle,
            style: TextStyles.dmSans(
              fontSize: 14,
              color: ColorTokens.textSecondary,
              height: 1.5,
            ),
            textAlign: TextAlign.center,
          ),
          if (mindfulPrompt.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: ColorTokens.primaryAccent.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: ColorTokens.primaryAccent.withValues(alpha: 0.25),
                ),
              ),
              child: Text(
                mindfulPrompt,
                style: TextStyles.dmSans(
                  fontSize: 13,
                  color: ColorTokens.textPrimary,
                  height: 1.45,
                ),
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _CircadianArcPainter extends CustomPainter {
  _CircadianArcPainter({required this.progress, required this.glow});

  final double progress;
  final double glow;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width / 2) - 14;

    final trackPaint = Paint()
      ..color = ColorTokens.surfaceBorder
      ..style = PaintingStyle.stroke
      ..strokeWidth = 10.0
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(center, radius, trackPaint);

    final activeSweep = (progress > 0 ? progress : 0.15) * 2 * math.pi;
    const startAngle = -math.pi / 2;

    final auraPaint = Paint()
      ..color =
          (progress > 0
                  ? ColorTokens.secondaryAccent
                  : ColorTokens.primaryAccent)
              .withValues(alpha: 0.15 + (glow * 0.1))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 18.0
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10);

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      startAngle,
      activeSweep,
      false,
      auraPaint,
    );

    final activePaint = Paint()
      ..shader = const SweepGradient(
        startAngle: 0.0,
        endAngle: math.pi * 2,
        colors: [
          ColorTokens.primaryAccent,
          ColorTokens.secondaryAccent,
          ColorTokens.twilightPurple,
          ColorTokens.primaryAccent,
        ],
        transform: GradientRotation(startAngle),
      ).createShader(Rect.fromCircle(center: center, radius: radius))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 10.0
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      startAngle,
      activeSweep,
      false,
      activePaint,
    );
  }

  @override
  bool shouldRepaint(covariant _CircadianArcPainter oldDelegate) {
    return oldDelegate.progress != progress || oldDelegate.glow != glow;
  }
}
