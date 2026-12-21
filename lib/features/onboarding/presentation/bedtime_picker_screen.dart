import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:doomless/core/theme/color_tokens.dart';
import 'package:doomless/core/theme/dusk_canvas.dart';
import 'package:doomless/core/theme/editorial_widgets.dart';
import 'package:doomless/core/theme/text_styles.dart';
import 'package:doomless/features/settings/data/preferences_repository.dart';
import 'package:doomless/platform/android/accessibility_channel.dart';
import 'permissions_screen.dart';

/// Editorial onboarding bedtime picker with live dynamic sigmoid curve preview.
class BedtimePickerScreen extends ConsumerStatefulWidget {
  const BedtimePickerScreen({super.key});

  @override
  ConsumerState<BedtimePickerScreen> createState() =>
      _BedtimePickerScreenState();
}

class _BedtimePickerScreenState extends ConsumerState<BedtimePickerScreen> {
  late final FixedExtentScrollController _hourController;
  late final FixedExtentScrollController _minuteController;
  late final FixedExtentScrollController _periodController;

  int _selectedHour12 = 11;
  int _selectedMinute = 0;
  bool _isPM = true;

  @override
  void initState() {
    super.initState();
    _hourController = FixedExtentScrollController(
      initialItem: _selectedHour12 - 1,
    );
    _minuteController = FixedExtentScrollController(
      initialItem: _selectedMinute,
    );
    _periodController = FixedExtentScrollController(initialItem: _isPM ? 1 : 0);
  }

  @override
  void dispose() {
    _hourController.dispose();
    _minuteController.dispose();
    _periodController.dispose();
    super.dispose();
  }

  TimeOfDay get _currentTimeOfDay {
    var hour24 = _selectedHour12 % 12;
    if (_isPM) hour24 += 12;
    return TimeOfDay(hour: hour24, minute: _selectedMinute);
  }

  String _formatTime(int totalMinutesRaw) {
    final normalizedMinutes = (totalMinutesRaw + 1440) % 1440;
    final h = normalizedMinutes ~/ 60;
    final m = normalizedMinutes % 60;
    final period = h >= 12 ? 'PM' : 'AM';
    final displayHour = (h % 12 == 0) ? 12 : (h % 12);
    final displayMinute = m.toString().padLeft(2, '0');
    return '$displayHour:$displayMinute $period';
  }

  @override
  Widget build(BuildContext context) {
    final durationMinutes = ref
        .watch(preferencesRepositoryProvider)
        .sunsetDurationMinutes;
    final tod = _currentTimeOfDay;
    final bedtimeTotal = tod.hour * 60 + tod.minute;
    final startLabel = _formatTime(bedtimeTotal - durationMinutes);
    final bedtimeLabel = _formatTime(bedtimeTotal);

    return Scaffold(
      backgroundColor: ColorTokens.background,
      body: DuskCanvas(
        mood: DuskMood.evening,
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: IntrinsicHeight(
                    child: Column(
                      children: [
                        // Clean top navigation + minimal step progress hairline
                        Padding(
                          padding: const EdgeInsets.fromLTRB(20, 12, 24, 0),
                          child: Row(
                            children: [
                              BackCircleButton(
                                onTap: () => Navigator.of(context).pop(),
                              ),
                              const Spacer(),
                              SizedBox(
                                width: 64,
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(2),
                                  child: LinearProgressIndicator(
                                    value: 0.5,
                                    minHeight: 3,
                                    backgroundColor: ColorTokens.textPrimary
                                        .withValues(alpha: 0.1),
                                    color: ColorTokens.primaryAccent,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Text(
                                '1 / 2',
                                style: TextStyles.dmSans(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  tabular: true,
                                  color: ColorTokens.textTertiary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 28),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                const SizedBox(height: 36),
                                const EyebrowLabel(
                                  'Nightly Rhythm',
                                  padding: EdgeInsets.only(bottom: 10),
                                ),
                                Text(
                                  'When do you want\nto sleep?',
                                  style: TextStyles.fraunces(
                                    fontSize: 34,
                                    fontWeight: FontWeight.w300,
                                    letterSpacing: -0.8,
                                    height: 1.15,
                                    color: ColorTokens.champagne,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  'We will begin softening your phone $durationMinutes minutes before bedtime along a gentle curve.',
                                  style: TextStyles.dmSans(
                                    fontSize: 15,
                                    color: ColorTokens.textSecondary,
                                    height: 1.5,
                                  ),
                                ),
                                const SizedBox(height: 30),
                                // Dynamic sunset curve visualization (replaces clip-art moon)
                                TonalSurface(
                                  color: ColorTokens.surfaceSubtle,
                                  radius: 24,
                                  padding: const EdgeInsets.fromLTRB(
                                    20,
                                    20,
                                    20,
                                    16,
                                  ),
                                  child: Column(
                                    children: [
                                      SizedBox(
                                        height: 68,
                                        width: double.infinity,
                                        child: CustomPaint(
                                          painter: _SunsetCurvePreviewPainter(),
                                        ),
                                      ),
                                      const SizedBox(height: 12),
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                'SOFTENS AT',
                                                style: TextStyles.dmSans(
                                                  fontSize: 10,
                                                  fontWeight: FontWeight.w600,
                                                  letterSpacing: 1.4,
                                                  color:
                                                      ColorTokens.textTertiary,
                                                ),
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                startLabel,
                                                style: TextStyles.dmSans(
                                                  fontSize: 13,
                                                  fontWeight: FontWeight.w600,
                                                  color:
                                                      ColorTokens.primaryAccent,
                                                  tabular: true,
                                                ),
                                              ),
                                            ],
                                          ),
                                          Text(
                                            '${durationMinutes}m fade',
                                            style: TextStyles.dmSans(
                                              fontSize: 11,
                                              color: ColorTokens.textTertiary,
                                              tabular: true,
                                            ),
                                          ),
                                          Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.end,
                                            children: [
                                              Text(
                                                'BEDTIME',
                                                style: TextStyles.dmSans(
                                                  fontSize: 10,
                                                  fontWeight: FontWeight.w600,
                                                  letterSpacing: 1.4,
                                                  color:
                                                      ColorTokens.textTertiary,
                                                ),
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                bedtimeLabel,
                                                style: TextStyles.dmSans(
                                                  fontSize: 13,
                                                  fontWeight: FontWeight.w600,
                                                  color: ColorTokens.champagne,
                                                  tabular: true,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 20),
                                TonalSurface(
                                  radius: 28,
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 8,
                                  ),
                                  child: SizedBox(
                                    height: 220,
                                    child: ShaderMask(
                                      shaderCallback: (bounds) =>
                                          const LinearGradient(
                                            begin: Alignment.topCenter,
                                            end: Alignment.bottomCenter,
                                            colors: [
                                              Colors.transparent,
                                              Colors.white,
                                              Colors.white,
                                              Colors.transparent,
                                            ],
                                            stops: [0.0, 0.25, 0.75, 1.0],
                                          ).createShader(bounds),
                                      blendMode: BlendMode.dstIn,
                                      child: Stack(
                                        alignment: Alignment.center,
                                        children: [
                                          Container(
                                            height: 58,
                                            margin: const EdgeInsets.symmetric(
                                              horizontal: 20,
                                            ),
                                            decoration: BoxDecoration(
                                              color: ColorTokens.primaryAccent
                                                  .withValues(alpha: 0.08),
                                              borderRadius:
                                                  BorderRadius.circular(16),
                                            ),
                                          ),
                                          Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              SizedBox(
                                                width: 68,
                                                child: ListWheelScrollView.useDelegate(
                                                  controller: _hourController,
                                                  itemExtent: 54,
                                                  physics:
                                                      const FixedExtentScrollPhysics(),
                                                  onSelectedItemChanged:
                                                      (idx) => setState(
                                                        () => _selectedHour12 =
                                                            idx + 1,
                                                      ),
                                                  childDelegate: ListWheelChildBuilderDelegate(
                                                    childCount: 12,
                                                    builder: (_, idx) {
                                                      final isSelected =
                                                          (idx + 1) ==
                                                          _selectedHour12;
                                                      return Center(
                                                        child: Text(
                                                          '${idx + 1}',
                                                          style: TextStyles.fraunces(
                                                            fontSize: isSelected
                                                                ? 34
                                                                : 24,
                                                            fontWeight:
                                                                isSelected
                                                                ? FontWeight
                                                                      .w400
                                                                : FontWeight
                                                                      .w300,
                                                            tabular: true,
                                                            color: isSelected
                                                                ? ColorTokens
                                                                      .champagne
                                                                : ColorTokens
                                                                      .textTertiary,
                                                          ),
                                                        ),
                                                      );
                                                    },
                                                  ),
                                                ),
                                              ),
                                              Text(
                                                ':',
                                                style: TextStyles.fraunces(
                                                  fontSize: 30,
                                                  fontWeight: FontWeight.w300,
                                                  color:
                                                      ColorTokens.primaryAccent,
                                                ),
                                              ),
                                              SizedBox(
                                                width: 68,
                                                child: ListWheelScrollView.useDelegate(
                                                  controller: _minuteController,
                                                  itemExtent: 54,
                                                  physics:
                                                      const FixedExtentScrollPhysics(),
                                                  onSelectedItemChanged:
                                                      (idx) => setState(
                                                        () => _selectedMinute =
                                                            idx,
                                                      ),
                                                  childDelegate: ListWheelChildBuilderDelegate(
                                                    childCount: 60,
                                                    builder: (_, idx) {
                                                      final isSelected =
                                                          idx ==
                                                          _selectedMinute;
                                                      return Center(
                                                        child: Text(
                                                          idx
                                                              .toString()
                                                              .padLeft(2, '0'),
                                                          style: TextStyles.fraunces(
                                                            fontSize: isSelected
                                                                ? 34
                                                                : 24,
                                                            fontWeight:
                                                                isSelected
                                                                ? FontWeight
                                                                      .w400
                                                                : FontWeight
                                                                      .w300,
                                                            tabular: true,
                                                            color: isSelected
                                                                ? ColorTokens
                                                                      .champagne
                                                                : ColorTokens
                                                                      .textTertiary,
                                                          ),
                                                        ),
                                                      );
                                                    },
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              SizedBox(
                                                width: 62,
                                                child: ListWheelScrollView.useDelegate(
                                                  controller: _periodController,
                                                  itemExtent: 54,
                                                  physics:
                                                      const FixedExtentScrollPhysics(),
                                                  onSelectedItemChanged:
                                                      (idx) => setState(
                                                        () => _isPM = idx == 1,
                                                      ),
                                                  childDelegate: ListWheelChildBuilderDelegate(
                                                    childCount: 2,
                                                    builder: (_, idx) {
                                                      final periodStr = idx == 0
                                                          ? 'AM'
                                                          : 'PM';
                                                      final isSelected =
                                                          (idx == 1) == _isPM;
                                                      return Center(
                                                        child: Text(
                                                          periodStr,
                                                          style: TextStyles.dmSans(
                                                            fontSize: isSelected
                                                                ? 16
                                                                : 14,
                                                            fontWeight:
                                                                isSelected
                                                                ? FontWeight
                                                                      .w600
                                                                : FontWeight
                                                                      .w400,
                                                            letterSpacing: 1.0,
                                                            color: isSelected
                                                                ? ColorTokens
                                                                      .primaryAccent
                                                                : ColorTokens
                                                                      .textTertiary,
                                                          ),
                                                        ),
                                                      );
                                                    },
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                                const Spacer(),
                                const SizedBox(height: 24),
                                SizedBox(
                                  height: 56,
                                  child: ElevatedButton(
                                    onPressed: () async {
                                      await ref
                                          .read(preferencesRepositoryProvider)
                                          .setBedtime(tod.hour, tod.minute);
                                      ref
                                          .read(
                                            preferencesRevisionProvider
                                                .notifier,
                                          )
                                          .bump();
                                      await AccessibilityChannel.syncSchedule();
                                      if (context.mounted) {
                                        Navigator.of(context).push(
                                          PageRouteBuilder(
                                            pageBuilder: (_, _, _) =>
                                                const PermissionsScreen(),
                                            transitionsBuilder:
                                                (_, animation, _, child) =>
                                                    FadeTransition(
                                                      opacity: animation,
                                                      child: child,
                                                    ),
                                          ),
                                        );
                                      }
                                    },
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Text(
                                          'Continue',
                                          style: TextStyles.dmSans(
                                            fontSize: 16,
                                            fontWeight: FontWeight.w600,
                                            height: 1.1,
                                            color: ColorTokens.background,
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        const Icon(
                                          Icons.arrow_forward_rounded,
                                          size: 19,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 20),
                              ],
                            ),
                          ),
                        ),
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

/// Minimalist sigmoid sunset curve preview painter (daylight -> twilight rest).
class _SunsetCurvePreviewPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final path = Path();
    final fillPath = Path();
    const steps = 60;
    const topY = 10.0;
    final bottomY = size.height - 6.0;

    for (int i = 0; i <= steps; i++) {
      final t = i / steps;
      final x = t * size.width;
      // Normalized descending sigmoid (bright left -> dim right)
      final raw = 1.0 / (1.0 + math.exp(9.0 * (t - 0.5)));
      final y = bottomY - raw * (bottomY - topY);
      if (i == 0) {
        path.moveTo(x, y);
        fillPath.moveTo(x, bottomY);
        fillPath.lineTo(x, y);
      } else {
        path.lineTo(x, y);
        fillPath.lineTo(x, y);
      }
    }
    fillPath.lineTo(size.width, bottomY);
    fillPath.close();

    // Subtle baseline
    canvas.drawLine(
      Offset(0, bottomY),
      Offset(size.width, bottomY),
      Paint()
        ..color = ColorTokens.textPrimary.withValues(alpha: 0.08)
        ..strokeWidth = 0.8,
    );

    // Warm atmospheric area wash under curve
    canvas.drawPath(
      fillPath,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [
            ColorTokens.champagne.withValues(alpha: 0.16),
            ColorTokens.primaryAccent.withValues(alpha: 0.12),
            ColorTokens.secondaryAccent.withValues(alpha: 0.06),
          ],
        ).createShader(Offset.zero & size),
    );

    // Crisp luminous curve stroke
    canvas.drawPath(
      path,
      Paint()
        ..shader = const LinearGradient(
          colors: [
            ColorTokens.champagne,
            ColorTokens.primaryAccent,
            ColorTokens.secondaryAccent,
          ],
        ).createShader(Offset.zero & size)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round,
    );

    // Start daylight dot + End bedtime glow dot
    final startRaw = 1.0 / (1.0 + math.exp(-4.5));
    final startY = bottomY - startRaw * (bottomY - topY);
    canvas.drawCircle(
      Offset(4, startY),
      3.5,
      Paint()..color = ColorTokens.champagne,
    );

    final endRaw = 1.0 / (1.0 + math.exp(4.5));
    final endY = bottomY - endRaw * (bottomY - topY);
    canvas.drawCircle(
      Offset(size.width - 4, endY),
      8,
      Paint()
        ..color = ColorTokens.secondaryAccent.withValues(alpha: 0.25)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    );
    canvas.drawCircle(
      Offset(size.width - 4, endY),
      4,
      Paint()..color = ColorTokens.secondaryAccent,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
