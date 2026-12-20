import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:doomless/core/theme/color_tokens.dart';
import 'package:doomless/core/theme/text_styles.dart';
import 'package:doomless/features/settings/data/preferences_repository.dart';
import 'package:doomless/platform/android/accessibility_channel.dart';
import 'permissions_screen.dart';

/// Onboarding wheel picker allowing the user to select their nightly bedtime.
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
      body: SafeArea(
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
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20.0,
                          vertical: 12.0,
                        ),
                        child: Row(
                          children: [
                            InkWell(
                              onTap: () => Navigator.of(context).pop(),
                              borderRadius: BorderRadius.circular(20),
                              child: Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: ColorTokens.surface,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: ColorTokens.surfaceBorder,
                                  ),
                                ),
                                child: const Icon(
                                  Icons.chevron_left_rounded,
                                  color: ColorTokens.textPrimary,
                                  size: 24,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 24.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const SizedBox(height: 12),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: Text(
                                      'When do you want\nto sleep?',
                                      style: TextStyles.fraunces(
                                        fontSize: 32,
                                        fontWeight: FontWeight.w600,
                                        height: 1.2,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 16),
                                  const Icon(
                                    Icons.bedtime_outlined,
                                    color: ColorTokens.primaryAccent,
                                    size: 32,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 14),
                              Text(
                                'We will start winding down your\nphone $durationMinutes minutes before this time.',
                                style: TextStyles.dmSans(
                                  fontSize: 16,
                                  color: ColorTokens.textSecondary.withValues(
                                    alpha: 0.85,
                                  ),
                                  height: 1.5,
                                ),
                              ),
                              const Spacer(),
                              const SizedBox(height: 24),
                              Container(
                                height: 240,
                                decoration: BoxDecoration(
                                  color: ColorTokens.surface,
                                  borderRadius: BorderRadius.circular(28),
                                  border: Border.all(
                                    color: ColorTokens.surfaceBorder,
                                    width: 1.5,
                                  ),
                                ),
                                child: Stack(
                                  alignment: Alignment.center,
                                  children: [
                                    Container(
                                      height: 64,
                                      margin: const EdgeInsets.symmetric(
                                        horizontal: 24,
                                      ),
                                      decoration: BoxDecoration(
                                        color: ColorTokens.textPrimary
                                            .withValues(alpha: 0.05),
                                        borderRadius: BorderRadius.circular(16),
                                      ),
                                    ),
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        SizedBox(
                                          width: 70,
                                          child: ListWheelScrollView.useDelegate(
                                            controller: _hourController,
                                            itemExtent: 54,
                                            physics:
                                                const FixedExtentScrollPhysics(),
                                            onSelectedItemChanged: (idx) =>
                                                setState(
                                                  () =>
                                                      _selectedHour12 = idx + 1,
                                                ),
                                            childDelegate:
                                                ListWheelChildBuilderDelegate(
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
                                                              ? 32
                                                              : 24,
                                                          fontWeight: isSelected
                                                              ? FontWeight.w700
                                                              : FontWeight.w500,
                                                          color: isSelected
                                                              ? ColorTokens
                                                                    .primaryAccent
                                                              : ColorTokens
                                                                    .textSecondary
                                                                    .withValues(
                                                                      alpha:
                                                                          0.35,
                                                                    ),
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
                                            fontSize: 32,
                                            fontWeight: FontWeight.w700,
                                            color: ColorTokens.primaryAccent,
                                          ),
                                        ),
                                        SizedBox(
                                          width: 70,
                                          child: ListWheelScrollView.useDelegate(
                                            controller: _minuteController,
                                            itemExtent: 54,
                                            physics:
                                                const FixedExtentScrollPhysics(),
                                            onSelectedItemChanged: (idx) =>
                                                setState(
                                                  () => _selectedMinute = idx,
                                                ),
                                            childDelegate:
                                                ListWheelChildBuilderDelegate(
                                                  childCount: 60,
                                                  builder: (_, idx) {
                                                    final isSelected =
                                                        idx == _selectedMinute;
                                                    return Center(
                                                      child: Text(
                                                        idx.toString().padLeft(
                                                          2,
                                                          '0',
                                                        ),
                                                        style: TextStyles.fraunces(
                                                          fontSize: isSelected
                                                              ? 32
                                                              : 24,
                                                          fontWeight: isSelected
                                                              ? FontWeight.w700
                                                              : FontWeight.w500,
                                                          color: isSelected
                                                              ? ColorTokens
                                                                    .primaryAccent
                                                              : ColorTokens
                                                                    .textSecondary
                                                                    .withValues(
                                                                      alpha:
                                                                          0.35,
                                                                    ),
                                                        ),
                                                      ),
                                                    );
                                                  },
                                                ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        SizedBox(
                                          width: 65,
                                          child: ListWheelScrollView.useDelegate(
                                            controller: _periodController,
                                            itemExtent: 54,
                                            physics:
                                                const FixedExtentScrollPhysics(),
                                            onSelectedItemChanged: (idx) =>
                                                setState(
                                                  () => _isPM = idx == 1,
                                                ),
                                            childDelegate:
                                                ListWheelChildBuilderDelegate(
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
                                                        style: TextStyles.fraunces(
                                                          fontSize: isSelected
                                                              ? 24
                                                              : 20,
                                                          fontWeight: isSelected
                                                              ? FontWeight.w700
                                                              : FontWeight.w500,
                                                          color: isSelected
                                                              ? ColorTokens
                                                                    .primaryAccent
                                                              : ColorTokens
                                                                    .textSecondary
                                                                    .withValues(
                                                                      alpha:
                                                                          0.35,
                                                                    ),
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
                              const SizedBox(height: 24),
                              Center(
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 20,
                                    vertical: 12,
                                  ),
                                  decoration: BoxDecoration(
                                    color: ColorTokens.surfaceSubtle,
                                    borderRadius: BorderRadius.circular(24),
                                    border: Border.all(
                                      color: ColorTokens.surfaceBorder,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(
                                        Icons.access_time_rounded,
                                        color: ColorTokens.primaryAccent,
                                        size: 18,
                                      ),
                                      const SizedBox(width: 8),
                                      RichText(
                                        text: TextSpan(
                                          style: TextStyles.dmSans(
                                            fontSize: 14,
                                            color: ColorTokens.textSecondary,
                                          ),
                                          children: [
                                            const TextSpan(
                                              text: 'Wind down starts at ',
                                            ),
                                            TextSpan(
                                              text: _formatWindDownStartTime(
                                                durationMinutes,
                                              ),
                                              style: TextStyles.dmSans(
                                                fontSize: 14,
                                                color:
                                                    ColorTokens.primaryAccent,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const Spacer(),
                              const SizedBox(height: 24),
                              SizedBox(
                                height: 58,
                                child: ElevatedButton(
                                  onPressed: () async {
                                    final tod = _currentTimeOfDay;
                                    await ref
                                        .read(preferencesRepositoryProvider)
                                        .setBedtime(tod.hour, tod.minute);
                                    ref
                                        .read(
                                          preferencesRevisionProvider.notifier,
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
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(
                                        'Continue',
                                        style: TextStyles.dmSans(
                                          fontSize: 17,
                                          fontWeight: FontWeight.w700,
                                          height: 1.2,
                                          color: ColorTokens.background,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      const Icon(
                                        Icons.arrow_forward_rounded,
                                        size: 20,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(height: 24),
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
    );
  }
}
