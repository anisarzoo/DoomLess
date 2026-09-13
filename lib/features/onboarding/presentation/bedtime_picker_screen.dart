import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:doomless/core/theme/color_tokens.dart';
import 'package:doomless/features/settings/data/preferences_repository.dart';
import 'permissions_screen.dart';

class BedtimePickerScreen extends ConsumerStatefulWidget {
  const BedtimePickerScreen({super.key});

  @override
  ConsumerState<BedtimePickerScreen> createState() => _BedtimePickerScreenState();
}

class _BedtimePickerScreenState extends ConsumerState<BedtimePickerScreen> {
  late FixedExtentScrollController _hourController;
  late FixedExtentScrollController _minuteController;
  late FixedExtentScrollController _periodController;

  int _selectedHour12 = 11; // 1..12
  int _selectedMinute = 0;  // 0..59
  bool _isPM = true;

  @override
  void initState() {
    super.initState();
    _hourController = FixedExtentScrollController(initialItem: _selectedHour12 - 1);
    _minuteController = FixedExtentScrollController(initialItem: _selectedMinute);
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
    int hour24 = _selectedHour12 % 12;
    if (_isPM) hour24 += 12;
    return TimeOfDay(hour: hour24, minute: _selectedMinute);
  }

  String _formatWindDownStartTime() {
    final tod = _currentTimeOfDay;
    final totalMinutes = tod.hour * 60 + tod.minute - 90;
    int normalizedMinutes = (totalMinutes + 1440) % 1440;
    final h = normalizedMinutes ~/ 60;
    final m = normalizedMinutes % 60;
    final period = h >= 12 ? 'PM' : 'AM';
    final displayHour = (h % 12 == 0) ? 12 : (h % 12);
    final displayMinute = m.toString().padLeft(2, '0');
    return '$displayHour:$displayMinute $period';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ColorTokens.background,
      body: SafeArea(
        child: Column(
          children: [
            // Top Bar
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 12.0),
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
                        border: Border.all(color: ColorTokens.surfaceBorder),
                      ),
                      child: const Icon(Icons.arrow_back_ios_new_rounded, color: ColorTokens.textPrimary, size: 18),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 28.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            'When do you want\nto sleep?',
                            style: GoogleFonts.fraunces(
                              fontSize: 32,
                              fontWeight: FontWeight.w600,
                              color: ColorTokens.textPrimary,
                              height: 1.2,
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Icon(
                          Icons.nightlight_round,
                          color: ColorTokens.primaryAccent,
                          size: 32,
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'We will start winding down your\nphone 90 minutes before this time.',
                      style: GoogleFonts.dmSans(
                        fontSize: 15,
                        color: ColorTokens.textSecondary.withValues(alpha: 0.8),
                        height: 1.5,
                      ),
                    ),
                    const Spacer(),
                    // Dark Glass Picker Card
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
                          // Highlight row
                          Container(
                            height: 64,
                            margin: const EdgeInsets.symmetric(horizontal: 24),
                            decoration: BoxDecoration(
                              color: ColorTokens.textPrimary.withValues(alpha: 0.05),
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              // Hours (1..12)
                              SizedBox(
                                width: 70,
                                child: ListWheelScrollView.useDelegate(
                                  controller: _hourController,
                                  itemExtent: 54,
                                  physics: const FixedExtentScrollPhysics(),
                                  onSelectedItemChanged: (idx) {
                                    setState(() => _selectedHour12 = idx + 1);
                                  },
                                  childDelegate: ListWheelChildBuilderDelegate(
                                    childCount: 12,
                                    builder: (context, idx) {
                                      final isSelected = (idx + 1) == _selectedHour12;
                                      return Center(
                                        child: Text(
                                          '${idx + 1}',
                                          style: GoogleFonts.fraunces(
                                            fontSize: isSelected ? 32 : 24,
                                            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                                            color: isSelected ? ColorTokens.primaryAccent : ColorTokens.textSecondary.withValues(alpha: 0.35),
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                              ),
                              Text(
                                ':',
                                style: GoogleFonts.fraunces(
                                  fontSize: 32,
                                  fontWeight: FontWeight.w700,
                                  color: ColorTokens.primaryAccent,
                                ),
                              ),
                              // Minutes (00..59)
                              SizedBox(
                                width: 70,
                                child: ListWheelScrollView.useDelegate(
                                  controller: _minuteController,
                                  itemExtent: 54,
                                  physics: const FixedExtentScrollPhysics(),
                                  onSelectedItemChanged: (idx) {
                                    setState(() => _selectedMinute = idx);
                                  },
                                  childDelegate: ListWheelChildBuilderDelegate(
                                    childCount: 60,
                                    builder: (context, idx) {
                                      final isSelected = idx == _selectedMinute;
                                      return Center(
                                        child: Text(
                                          idx.toString().padLeft(2, '0'),
                                          style: GoogleFonts.fraunces(
                                            fontSize: isSelected ? 32 : 24,
                                            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                                            color: isSelected ? ColorTokens.primaryAccent : ColorTokens.textSecondary.withValues(alpha: 0.35),
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              // AM / PM
                              SizedBox(
                                width: 65,
                                child: ListWheelScrollView.useDelegate(
                                  controller: _periodController,
                                  itemExtent: 54,
                                  physics: const FixedExtentScrollPhysics(),
                                  onSelectedItemChanged: (idx) {
                                    setState(() => _isPM = idx == 1);
                                  },
                                  childDelegate: ListWheelChildBuilderDelegate(
                                    childCount: 2,
                                    builder: (context, idx) {
                                      final periodStr = idx == 0 ? 'AM' : 'PM';
                                      final isSelected = (idx == 1) == _isPM;
                                      return Center(
                                        child: Text(
                                          periodStr,
                                          style: GoogleFonts.fraunces(
                                            fontSize: isSelected ? 24 : 20,
                                            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                                            color: isSelected ? ColorTokens.primaryAccent : ColorTokens.textSecondary.withValues(alpha: 0.35),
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
                    // Wind down summary pill
                    Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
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
                            const Icon(Icons.access_time_rounded, color: ColorTokens.primaryAccent, size: 18),
                            const SizedBox(width: 8),
                            RichText(
                              text: TextSpan(
                                style: GoogleFonts.dmSans(
                                  fontSize: 14,
                                  color: ColorTokens.textSecondary,
                                ),
                                children: [
                                  const TextSpan(text: 'Wind down starts at '),
                                  TextSpan(
                                    text: _formatWindDownStartTime(),
                                    style: TextStyle(
                                      color: ColorTokens.primaryAccent,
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
                    // Continue Button
                    SizedBox(
                      height: 58,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: ColorTokens.primaryAccent,
                          foregroundColor: const Color(0xFF0F0F14),
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                        ),
                        onPressed: () async {
                          final tod = _currentTimeOfDay;
                          await ref
                              .read(preferencesRepositoryProvider)
                              .setBedtime(tod.hour, tod.minute);
                          if (context.mounted) {
                            Navigator.of(context).push(
                              PageRouteBuilder(
                                pageBuilder: (context, animation, secondaryAnimation) =>
                                    const PermissionsScreen(),
                                transitionsBuilder:
                                    (context, animation, secondaryAnimation, child) {
                                  return FadeTransition(opacity: animation, child: child);
                                },
                              ),
                            );
                          }
                        },
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              'Continue',
                              style: GoogleFonts.dmSans(
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(width: 8),
                            const Icon(Icons.arrow_forward, size: 20),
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
    );
  }
}
