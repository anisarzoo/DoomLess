import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:doomless/core/theme/color_tokens.dart';
import 'package:doomless/core/database/doomless_database.dart';
import 'package:doomless/features/settings/data/preferences_repository.dart';

class StatsView extends ConsumerStatefulWidget {
  const StatsView({super.key});

  @override
  ConsumerState<StatsView> createState() => _StatsViewState();
}

class _StatsViewState extends ConsumerState<StatsView> {
  List<SleepLog> _logs = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadLogs();
  }

  Future<void> _loadLogs() async {
    try {
      final db = ref.read(doomlessDatabaseProvider);
      final logs = await db.getAllLogs();
      if (mounted) {
        setState(() {
          _logs = logs;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(40),
          child: CircularProgressIndicator(color: ColorTokens.primaryAccent),
        ),
      );
    }

    final prefs = ref.watch(preferencesRepositoryProvider);
    final targetDuration = prefs.sunsetDurationMinutes;

    // Calculate real stats from database
    final now = DateTime.now();
    final sevenDaysAgo = now.subtract(const Duration(days: 7));
    final recentLogs = _logs.where((l) => l.date.isAfter(sevenDaysAgo)).toList();

    int weeklySuccessNights = 0;
    int totalMinutesAllTime = 0;
    int totalSuccessAllTime = 0;

    for (final log in _logs) {
      if (log.success) {
        totalSuccessAllTime++;
        totalMinutesAllTime += log.windDownDurationMinutes;
      }
    }

    for (final log in recentLogs) {
      if (log.success) {
        weeklySuccessNights++;
      }
    }

    final avgMinutes = totalSuccessAllTime > 0
        ? (totalMinutesAllTime / totalSuccessAllTime).round()
        : targetDuration;

    final completionRate = _logs.isNotEmpty
        ? ((totalSuccessAllTime / _logs.length) * 100).round()
        : 100;

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Your Weekly Rhythm',
            style: GoogleFonts.fraunces(
              fontSize: 28,
              fontWeight: FontWeight.w600,
              color: ColorTokens.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Live metrics calculated from your real on-device sleep logs.',
            style: GoogleFonts.dmSans(
              fontSize: 14,
              color: ColorTokens.textSecondary.withValues(alpha: 0.8),
            ),
          ),
          const SizedBox(height: 24),

          // 7-Day Sparkline Bar Chart Card
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: const Color(0xFF151828),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.08),
                width: 1.5,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Sunset Completion',
                      style: GoogleFonts.dmSans(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: ColorTokens.textPrimary,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: ColorTokens.primaryAccent.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        _logs.isEmpty ? 'Live Data' : '$weeklySuccessNights Nights',
                        style: GoogleFonts.dmSans(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: ColorTokens.primaryAccent,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                // Dynamic 7-day bars based on real logs
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: _buildPast7DaysBars(),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // 2x2 Grid of Intuitive Wind-Down Stats
          Row(
            children: [
              Expanded(
                child: _buildStatCard(
                  icon: Icons.timer_outlined,
                  title: 'Wind-Down Avg',
                  value: '$avgMinutes mins',
                  subtitle: totalSuccessAllTime > 0
                      ? 'Avg across recorded nights'
                      : 'Configured sunset duration',
                  accentColor: ColorTokens.primaryAccent,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: _buildStatCard(
                  icon: Icons.nightlight_round,
                  title: 'Weekly Rhythm',
                  value: '$weeklySuccessNights nights',
                  subtitle: 'Completed sunsets this week',
                  accentColor: const Color(0xFFE8836B),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _buildStatCard(
                  icon: Icons.spa_outlined,
                  title: 'Total Mindful Time',
                  value: '$totalMinutesAllTime mins',
                  subtitle: 'Cumulative screen-free calm',
                  accentColor: const Color(0xFF7EC8A0),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: _buildStatCard(
                  icon: Icons.check_circle_outline_rounded,
                  title: 'Completion Rate',
                  value: '$completionRate%',
                  subtitle: 'Sunsets finished peacefully',
                  accentColor: const Color(0xFFC8C8D4),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Best Night This Week Highlight Card
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: const Color(0xFF151828),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: ColorTokens.secondaryAccent.withValues(alpha: 0.35),
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: ColorTokens.secondaryAccent.withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.auto_awesome_rounded,
                    color: ColorTokens.secondaryAccent,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Best Night This Week',
                        style: GoogleFonts.dmSans(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: ColorTokens.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _logs.isEmpty
                            ? 'Complete your first sunset tonight to unlock consistency insights.'
                            : 'You consistently wound down without late-night scrolling.',
                        style: GoogleFonts.dmSans(
                          fontSize: 13,
                          color: ColorTokens.textSecondary.withValues(alpha: 0.85),
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Empowering Status Card
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  const Color(0xFF151828),
                  ColorTokens.primaryAccent.withValues(alpha: 0.12),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: ColorTokens.primaryAccent.withValues(alpha: 0.25),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                      Text(
                        '100% Private & On-Device',
                        style: GoogleFonts.dmSans(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: ColorTokens.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Your sleep routines and wind-down history stay entirely on your phone. No tracking, no ads, and no cloud data collection.',
                        style: GoogleFonts.dmSans(
                          fontSize: 13,
                          color: ColorTokens.textSecondary.withValues(alpha: 0.85),
                          height: 1.4,
                        ),
                      ),
               ],
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  List<Widget> _buildPast7DaysBars() {
    final now = DateTime.now();
    final dayNames = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final widgets = <Widget>[];

    for (int i = 6; i >= 0; i--) {
      final dayDate = now.subtract(Duration(days: i));
      final dayLabel = dayNames[dayDate.weekday - 1];
      final isToday = i == 0;

      // Check if there is a successful log on this date
      final logForDay = _logs.cast<SleepLog?>().firstWhere(
        (l) =>
            l != null &&
            l.date.year == dayDate.year &&
            l.date.month == dayDate.month &&
            l.date.day == dayDate.day &&
            l.success,
        orElse: () => null,
      );

      final hasLog = logForDay != null;
      final minutes = logForDay?.windDownDurationMinutes ?? 0;
      final fraction = hasLog
          ? (minutes / 60.0).clamp(0.4, 1.0)
          : (isToday ? 0.3 : 0.18);
      widgets.add(_buildDayBar(dayLabel, fraction, hasLog, minutes, isToday: isToday));
    }
    return widgets;
  }

  Widget _buildDayBar(String day, double fraction, bool isCompleted, int minutes, {bool isToday = false}) {
    final height = (fraction * 100).clamp(22.0, 100.0);
    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        if (isCompleted) ...[
          Text(
            '${minutes}m',
            style: GoogleFonts.dmSans(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: ColorTokens.primaryAccent,
            ),
          ),
          const SizedBox(height: 4),
        ] else ...[
          const SizedBox(height: 18),
        ],
        Container(
          width: 32,
          height: 100,
          alignment: Alignment.bottomCenter,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 600),
            curve: Curves.easeInOutCubic,
            width: 28,
            height: height,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: isToday
                    ? [
                        ColorTokens.primaryAccent,
                        ColorTokens.primaryAccent.withValues(alpha: 0.75),
                      ]
                    : isCompleted
                        ? [
                            ColorTokens.primaryAccent.withValues(alpha: 0.85),
                            ColorTokens.primaryAccent.withValues(alpha: 0.45),
                          ]
                        : [
                            Colors.white.withValues(alpha: 0.14),
                            Colors.white.withValues(alpha: 0.04),
                          ],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
              borderRadius: BorderRadius.circular(8),
              border: isToday
                  ? Border.all(color: ColorTokens.primaryAccent, width: 1.5)
                  : null,
            ),
          ),
        ),
        const SizedBox(height: 10),
        Text(
          day,
          style: GoogleFonts.dmSans(
            fontSize: 12,
            fontWeight: isToday ? FontWeight.w700 : FontWeight.w500,
            color: isToday ? ColorTokens.primaryAccent : ColorTokens.textSecondary,
          ),
        ),
      ],
    );
  }

  Widget _buildStatCard({
    required IconData icon,
    required String title,
    required String value,
    required String subtitle,
    required Color accentColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF151828),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.08),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: accentColor, size: 20),
              ),
              const Spacer(),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            value,
            style: GoogleFonts.fraunces(
              fontSize: 22,
              fontWeight: FontWeight.w600,
              color: ColorTokens.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: GoogleFonts.dmSans(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: ColorTokens.textSecondary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: GoogleFonts.dmSans(
              fontSize: 11,
              color: ColorTokens.textSecondary.withValues(alpha: 0.6),
            ),
          ),
        ],
      ),
    );
  }
}
