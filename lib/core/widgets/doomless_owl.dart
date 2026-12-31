import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:doomless/core/theme/color_tokens.dart';

/// Expression states for the modular [DoomLessOwl] mascot (`V4-C` rig).
enum OwlMood {
  /// Bright, gentle, rested daylight expression.
  awake,

  /// Golden-hour sleepy yawn as wind-down begins.
  yawning,

  /// Twilight mid-blink — one eye shut, one heavily drooping.
  midBlink,

  /// Deep peaceful rest with closed smiling eyes and soft `z` cue.
  sleeping,

  /// Playful one-eye-open peek when snoozed or paused tonight.
  snoozed,

  /// Rested morning expression with wide happy `^ ^` eyes.
  morning,

  /// Cozy empty-journal state with a little open book resting on the moon.
  reading;

  /// Derives the appropriate evening owl mood from normalized sunset progress.
  static OwlMood fromProgress(
    double progress, {
    bool isSnoozed = false,
    bool isSkipped = false,
  }) {
    if (isSnoozed || isSkipped) return OwlMood.snoozed;
    if (progress <= 0.0) return OwlMood.awake;
    if (progress < 0.35) return OwlMood.yawning;
    if (progress < 0.75) return OwlMood.midBlink;
    return OwlMood.sleeping;
  }
}

/// Reusable vector mascot widget built from DoomLess's `V4-C` Moon-Hammock Owl.
///
/// Honors system `Reduce Motion` automatically when [animate] is enabled.
class DoomLessOwl extends StatefulWidget {
  const DoomLessOwl({
    super.key,
    required this.mood,
    this.size = 64,
    this.animate = true,
  });

  final OwlMood mood;
  final double size;
  final bool animate;

  @override
  State<DoomLessOwl> createState() => _DoomLessOwlState();
}

class _DoomLessOwlState extends State<DoomLessOwl>
    with SingleTickerProviderStateMixin {
  late final AnimationController _bobController;

  @override
  void initState() {
    super.initState();
    _bobController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3600),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (!widget.animate || reduceMotion) {
      _bobController.stop();
    } else if (!_bobController.isAnimating) {
      _bobController.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(covariant DoomLessOwl oldWidget) {
    super.didUpdateWidget(oldWidget);
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (!widget.animate || reduceMotion) {
      _bobController.stop();
    } else if (!_bobController.isAnimating) {
      _bobController.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _bobController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _bobController,
        builder: (context, child) {
          final dy = widget.animate
              ? math.sin(_bobController.value * math.pi) * -(widget.size * 0.03)
              : 0.0;
          return Transform.translate(offset: Offset(0, dy), child: child);
        },
        child: SizedBox(
          width: widget.size,
          height: widget.size,
          child: CustomPaint(painter: _DoomLessOwlPainter(mood: widget.mood)),
        ),
      ),
    );
  }
}

class _DoomLessOwlPainter extends CustomPainter {
  const _DoomLessOwlPainter({required this.mood});

  final OwlMood mood;

  static const _ink = Color(0xFF1A1722);
  static const _ivory = ColorTokens.textPrimary; // #FAF3E8
  static const _amber = ColorTokens.primaryAccent; // #F5A623
  static const _coral = ColorTokens.secondaryAccent; // #E8836B

  @override
  void paint(Canvas canvas, Size size) {
    final scale = math.min(size.width, size.height) / 256.0;
    canvas.save();
    canvas.scale(scale, scale);

    // 1. Optional gentle morning dawn arc behind the owl
    if (mood == OwlMood.morning) {
      canvas.drawArc(
        Rect.fromCircle(center: const Offset(128, 128), radius: 102),
        math.pi * 1.16,
        math.pi * 0.68,
        false,
        Paint()
          ..color = _ivory.withValues(alpha: 0.35)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5
          ..strokeCap = StrokeCap.round,
      );
      canvas.drawCircle(const Offset(128, 24), 7, Paint()..color = _amber);
    }

    // 2. Reclining ivory crescent hammock moon
    final moonPath = Path()
      ..moveTo(30, 132)
      ..cubicTo(26, 190, 70, 230, 128, 230)
      ..cubicTo(186, 230, 230, 190, 226, 132)
      ..cubicTo(209, 164, 174, 182, 128, 182)
      ..cubicTo(82, 182, 47, 164, 30, 132)
      ..close();
    canvas.drawPath(moonPath, Paint()..color = _ivory);

    // 3. Plump warm amber owl head nestled in the crescent
    canvas.save();
    canvas.translate(0, -10);
    if (mood == OwlMood.midBlink) {
      canvas.translate(128, 134);
      canvas.rotate(-0.05);
      canvas.translate(-128, -134);
    } else if (mood == OwlMood.snoozed) {
      canvas.translate(128, 134);
      canvas.rotate(0.06);
      canvas.translate(-128, -134);
    }

    final headPath = Path()
      ..moveTo(59, 144)
      ..cubicTo(55, 104, 68, 72, 82, 70)
      ..cubicTo(93, 68, 104, 88, 118, 90)
      ..cubicTo(128, 86, 136, 86, 146, 90)
      ..cubicTo(160, 88, 171, 68, 182, 70)
      ..cubicTo(196, 72, 207, 104, 203, 144)
      ..cubicTo(199, 178, 174, 196, 128, 196)
      ..cubicTo(82, 196, 63, 178, 59, 144)
      ..close();
    canvas.drawPath(headPath, Paint()..color = _amber);

    // Warm ivory heart-curved face mask
    final maskPath = Path()
      ..moveTo(128, 120)
      ..cubicTo(112, 98, 76, 108, 76, 140)
      ..cubicTo(76, 168, 100, 184, 128, 186)
      ..cubicTo(156, 184, 180, 168, 180, 140)
      ..cubicTo(180, 108, 144, 98, 128, 120)
      ..close();
    canvas.drawPath(maskPath, Paint()..color = _ivory);

    // Soft coral blush cheeks
    final blushPaint = Paint()..color = _coral.withValues(alpha: 0.72);
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(88, 158), width: 19, height: 11),
      blushPaint,
    );
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(168, 158), width: 19, height: 11),
      blushPaint,
    );

    // Eyes by mood
    _paintEyes(canvas);

    // Rounded cute coral beak (or cozy yawn mouth)
    if (mood == OwlMood.yawning) {
      canvas.drawOval(
        Rect.fromCenter(center: const Offset(128, 163), width: 18, height: 22),
        Paint()..color = _ink,
      );
      canvas.drawOval(
        Rect.fromCenter(center: const Offset(128, 168), width: 11, height: 8),
        Paint()..color = _coral,
      );
    } else {
      final beak = Path()
        ..moveTo(118, 152)
        ..lineTo(138, 152)
        ..cubicTo(136, 164, 132, 170, 128, 170)
        ..cubicTo(124, 170, 120, 164, 118, 152)
        ..close();
      canvas.drawPath(beak, Paint()..color = _coral);
    }
    canvas.restore();

    // 4. Foreground props: book for reading, or draped wing-paws otherwise
    if (mood == OwlMood.reading) {
      final leftPage = Path()
        ..moveTo(46, 168)
        ..quadraticBezierTo(86, 156, 128, 174)
        ..lineTo(128, 214)
        ..quadraticBezierTo(86, 200, 46, 210)
        ..close();
      final rightPage = Path()
        ..moveTo(210, 168)
        ..quadraticBezierTo(170, 156, 128, 174)
        ..lineTo(128, 214)
        ..quadraticBezierTo(170, 200, 210, 210)
        ..close();
      canvas.drawPath(leftPage, Paint()..color = _ivory);
      canvas.drawPath(rightPage, Paint()..color = _coral);
      final linePaint = Paint()
        ..color = _ink.withValues(alpha: 0.25)
        ..strokeWidth = 3.5
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(const Offset(66, 182), const Offset(108, 186), linePaint);
      canvas.drawLine(const Offset(66, 194), const Offset(108, 198), linePaint);
    } else {
      _drawWingPaw(canvas, const Offset(76, 182), 14 * math.pi / 180);
      _drawWingPaw(canvas, const Offset(180, 182), -14 * math.pi / 180);
    }

    // 5. Floating quiet 'z' for deep sleep
    if (mood == OwlMood.sleeping) {
      final zPaint = Paint()
        ..color = _ivory.withValues(alpha: 0.85)
        ..strokeWidth = 7
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke;
      final zPath = Path()
        ..moveTo(188, 36)
        ..lineTo(214, 36)
        ..lineTo(190, 60)
        ..lineTo(216, 60);
      canvas.drawPath(zPath, zPaint);
    }

    canvas.restore();
  }

  void _paintEyes(Canvas canvas) {
    final eyeStroke = Paint()
      ..color = _ink
      ..strokeWidth = 9.5
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    void closedDown(double cx) {
      final p = Path()
        ..moveTo(cx - 13, 140)
        ..quadraticBezierTo(cx, 152, cx + 13, 140);
      canvas.drawPath(p, eyeStroke);
    }

    void closedHappy(double cx) {
      final p = Path()
        ..moveTo(cx - 13, 143)
        ..quadraticBezierTo(cx, 127, cx + 13, 143);
      canvas.drawPath(p, eyeStroke);
    }

    void openRound(double cx) {
      canvas.drawCircle(Offset(cx, 138), 11.5, Paint()..color = _ink);
      canvas.drawCircle(Offset(cx + 3.5, 134), 3.6, Paint()..color = _ivory);
    }

    void heavyDroop(double cx) {
      canvas.drawCircle(Offset(cx, 140), 11.5, Paint()..color = _ink);
      canvas.drawCircle(Offset(cx - 3, 143), 3.0, Paint()..color = _ivory);
      final lid = Path()
        ..moveTo(cx - 16, 136)
        ..cubicTo(cx - 12, 122, cx + 12, 122, cx + 16, 136)
        ..cubicTo(cx + 5, 141, cx - 5, 141, cx - 16, 136)
        ..close();
      canvas.drawPath(lid, Paint()..color = _amber);
      final lidLine = Path()
        ..moveTo(cx - 15, 136)
        ..quadraticBezierTo(cx, 142, cx + 15, 136);
      canvas.drawPath(
        lidLine,
        Paint()
          ..color = _ink
          ..strokeWidth = 6
          ..strokeCap = StrokeCap.round
          ..style = PaintingStyle.stroke,
      );
    }

    switch (mood) {
      case OwlMood.awake:
        openRound(102);
        openRound(154);
      case OwlMood.yawning:
        closedHappy(102);
        closedHappy(154);
      case OwlMood.midBlink:
        closedDown(102);
        heavyDroop(154);
      case OwlMood.sleeping:
      case OwlMood.reading:
        closedDown(102);
        closedDown(154);
      case OwlMood.snoozed:
        openRound(102);
        closedDown(154);
      case OwlMood.morning:
        closedHappy(102);
        closedHappy(154);
    }
  }

  void _drawWingPaw(Canvas canvas, Offset center, double angle) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(angle);
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: 44, height: 24),
      Paint()..color = _coral,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _DoomLessOwlPainter oldDelegate) {
    return oldDelegate.mood != mood;
  }
}
