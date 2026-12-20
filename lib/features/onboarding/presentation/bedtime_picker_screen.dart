import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:doomless/core/theme/color_tokens.dart';
import 'package:doomless/core/theme/dusk_canvas.dart';
import 'package:doomless/core/theme/editorial_widgets.dart';
import 'package:doomless/core/theme/text_styles.dart';
import 'package:doomless/features/settings/data/preferences_repository.dart';
import 'package:doomless/platform/android/accessibility_channel.dart';
import 'permissions_screen.dart';

/// Editorial onboarding bedtime wheel picker with bespoke crescent moon art.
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

  String _formatWindDownStartTime(int durationMinutes) {
    final tod = _currentTimeOfDay;
    final totalMinutes = tod.hour * 60 + tod.minute - durationMinutes;
    final normalizedMinutes = (totalMinutes + 1440) % 1440;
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
                        Padding(
                          padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                          child: Row(
                            children: [
                              BackCircleButton(
                                onTap: () => Navigator.of(context).pop(),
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
                                Center(
                                  child: SvgPicture.asset(
                                    'assets/svg/bedtime_moon.svg',
                                    width: 118,
                                    height: 118,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'When do you want\nto sleep?',
                                  style: TextStyles.fraunces(
                                    fontSize: 32,
                                    fontWeight: FontWeight.w300,
                                    letterSpacing: -0.7,
                                    height: 1.18,
                                    color: ColorTokens.champagne,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  'We will begin softening your phone $durationMinutes minutes before this time.',
                                  style: TextStyles.dmSans(
                                    fontSize: 15,
                                    color: ColorTokens.textSecondary,
                                    height: 1.5,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                                const Spacer(),
                                const SizedBox(height: 20),
                                TonalSurface(
                                  radius: 28,
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 8,
                                  ),
                                  child: SizedBox(
                                    height: 224,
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
                                const SizedBox(height: 20),
                                Center(
                                  child: Text(
                                    'Wind-down starts at ${_formatWindDownStartTime(durationMinutes)}',
                                    style: TextStyles.dmSans(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w500,
                                      color: ColorTokens.primaryAccent,
                                      tabular: true,
                                    ),
                                  ),
                                ),
                                const Spacer(),
                                const SizedBox(height: 24),
                                SizedBox(
                                  height: 56,
                                  child: ElevatedButton(
                                    onPressed: () async {
                                      final tod = _currentTimeOfDay;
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
