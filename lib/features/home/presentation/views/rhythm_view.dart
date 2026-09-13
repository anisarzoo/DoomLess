import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:doomless/core/theme/color_tokens.dart';
import 'package:doomless/core/database/doomless_database.dart';
import 'package:doomless/features/settings/data/preferences_repository.dart';

class RhythmView extends ConsumerStatefulWidget {
  const RhythmView({super.key});

  @override
  ConsumerState<RhythmView> createState() => _RhythmViewState();
}

class _RhythmViewState extends ConsumerState<RhythmView> {
  List<SleepLog> _logs = [];
  bool _isLoading = true;
  bool _isScienceExpanded = false;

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

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Sleep Rhythm',
                    style: GoogleFonts.fraunces(
                      fontSize: 26,
                      fontWeight: FontWeight.w600,
                      color: ColorTokens.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Consistency without streak pressure.',
                    style: GoogleFonts.dmSans(
                      fontSize: 14,
                      color: ColorTokens.textSecondary,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: ColorTokens.primaryAccent.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: ColorTokens.primaryAccent.withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.nightlight_round,
                      size: 14,
                      color: ColorTokens.primaryAccent,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '$weeklySuccessNights nights',
                      style: GoogleFonts.dmSans(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: ColorTokens.primaryAccent,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 18),

          // 7-Day Sparkline Bar Chart Card
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: ColorTokens.surface,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: ColorTokens.surfaceBorder, width: 1),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Past 7 Days',
                      style: GoogleFonts.dmSans(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: ColorTokens.textPrimary,
                      ),
                    ),
                    Text(
                      'Avg: $avgMinutes min',
                      style: GoogleFonts.dmSans(
                        fontSize: 13,
                        color: ColorTokens.primaryAccent,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: _buildPast7DaysBars(),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // 2x2 Quick Rhythm Summary Cards
          Row(
            children: [
              Expanded(
                child: _buildMetricPill(
                  icon: Icons.timer_outlined,
                  title: 'Wind-Down Avg',
                  value: '$avgMinutes m',
                  accentColor: ColorTokens.primaryAccent,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildMetricPill(
                  icon: Icons.spa_outlined,
                  title: 'Total Rest Time',
                  value: '$totalMinutesAllTime m',
                  accentColor: ColorTokens.secondaryAccent,
                ),
              ),
            ],
          ),

          const SizedBox(height: 22),

          // Sunset Science Expandable Insight Card
          GestureDetector(
            onTap: () => setState(() => _isScienceExpanded = !_isScienceExpanded),
            child: Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: ColorTokens.surfaceSubtle,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: ColorTokens.surfaceBorder,
                  width: 1,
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
                          color: ColorTokens.primaryAccent.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.auto_awesome_outlined,
                          color: ColorTokens.primaryAccent,
                          size: 18,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'The Science of Soft Wind-Downs',
                          style: GoogleFonts.dmSans(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: ColorTokens.textPrimary,
                          ),
                        ),
                      ),
                      Icon(
                        _isScienceExpanded
                            ? Icons.keyboard_arrow_up_rounded
                            : Icons.keyboard_arrow_down_rounded,
                        color: ColorTokens.textSecondary,
                        size: 20,
                      ),
                    ],
                  ),
                  if (_isScienceExpanded) ...[
                    const SizedBox(height: 14),
                    Text(
                      'DoomLess applies a mathematical sigmoid curve rather than sudden lockouts. As bedtime nears, screen temperature transitions down to 1800K, signaling the pineal gland to release melatonin organically.',
                      style: GoogleFonts.dmSans(
                        fontSize: 13,
                        color: ColorTokens.textSecondary,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Microscopic tactile resistance breaks dopamine scrolling loops without restricting your phone.',
                      style: GoogleFonts.dmSans(
                        fontSize: 13,
                        color: ColorTokens.textSecondary,
                        height: 1.5,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),

          const SizedBox(height: 24),

          // Nightly Sessions Journal Header
          Text(
            'Nightly Journal',
            style: GoogleFonts.fraunces(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: ColorTokens.textPrimary,
            ),
          ),
          const SizedBox(height: 10),

          if (_logs.isEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 32),
              decoration: BoxDecoration(
                color: ColorTokens.surface,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: ColorTokens.surfaceBorder),
              ),
              child: Center(
                child: Column(
                  children: [
                    Icon(
                      Icons.nightlight_outlined,
                      size: 36,
                      color: ColorTokens.primaryAccent.withValues(alpha: 0.6),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Your first sleep reflection will appear tonight.',
                      style: GoogleFonts.dmSans(
                        fontSize: 14,
                        color: ColorTokens.textSecondary,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            )
          else
            ..._logs.map((log) => _buildJournalCard(log)),

          const SizedBox(height: 80), // extra padding for floating dock
        ],
      ),
    );
  }

  Widget _buildMetricPill({
    required IconData icon,
    required String title,
    required String value,
    required Color accentColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: ColorTokens.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: ColorTokens.surfaceBorder),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: accentColor.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: accentColor, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: GoogleFonts.fraunces(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: ColorTokens.textPrimary,
                  ),
                ),
                Text(
                  title,
                  style: GoogleFonts.dmSans(
                    fontSize: 11,
                    color: ColorTokens.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildPast7DaysBars() {
    final now = DateTime.now();
    final dayNames = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    final widgets = <Widget>[];

    for (int i = 6; i >= 0; i--) {
      final dayDate = now.subtract(Duration(days: i));
      final dayLabel = dayNames[dayDate.weekday - 1];
      final isToday = i == 0;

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
          ? (minutes / 60.0).clamp(0.35, 1.0)
          : (isToday ? 0.25 : 0.15);

      final height = (fraction * 70).clamp(16.0, 70.0);

      widgets.add(
        Column(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            if (hasLog)
              Text(
                '${minutes}m',
                style: GoogleFonts.dmSans(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: ColorTokens.primaryAccent,
                ),
              )
            else
              const SizedBox(height: 14),
            const SizedBox(height: 4),
            Container(
              width: 24,
              height: 70,
              alignment: Alignment.bottomCenter,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 500),
                curve: Curves.easeInOutCubic,
                width: 20,
                height: height,
                decoration: BoxDecoration(
                  color: isToday
                      ? ColorTokens.primaryAccent
                      : hasLog
                          ? ColorTokens.primaryAccent.withValues(alpha: 0.7)
                          : ColorTokens.surfaceSubtle,
                  borderRadius: BorderRadius.circular(6),
                  border: isToday
                      ? Border.all(color: ColorTokens.primaryAccent, width: 1.5)
                      : null,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              dayLabel,
              style: GoogleFonts.dmSans(
                fontSize: 11,
                fontWeight: isToday ? FontWeight.w700 : FontWeight.w500,
                color: isToday ? ColorTokens.primaryAccent : ColorTokens.textSecondary,
              ),
            ),
          ],
        ),
      );
    }
    return widgets;
  }

  Widget _buildJournalCard(SleepLog log) {
    final dateStr = _formatDate(log.date);
    final rating = log.rating ?? 0;
    final factors = log.factors?.split(',').where((f) => f.trim().isNotEmpty).toList() ?? [];

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: ColorTokens.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: ColorTokens.surfaceBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                dateStr,
                style: GoogleFonts.dmSans(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: ColorTokens.textPrimary,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: ColorTokens.success.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '${log.windDownDurationMinutes}m wind-down',
                  style: GoogleFonts.dmSans(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: ColorTokens.success,
                  ),
                ),
              ),
            ],
          ),
          if (rating > 0) ...[
            const SizedBox(height: 8),
            Row(
              children: List.generate(5, (index) {
                final isFilled = index < rating;
                return Icon(
                  isFilled ? Icons.nightlight_round : Icons.nightlight_outlined,
                  size: 14,
                  color: isFilled ? ColorTokens.primaryAccent : ColorTokens.textTertiary,
                );
              }),
            ),
          ],
          if (factors.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: factors.map((tag) {
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: ColorTokens.surfaceSubtle,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: ColorTokens.surfaceBorder),
                  ),
                  child: Text(
                    tag.trim(),
                    style: GoogleFonts.dmSans(
                      fontSize: 11,
                      color: ColorTokens.textSecondary,
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ],
      ),
    );
  }

  String _formatDate(DateTime dt) {
    final now = DateTime.now();
    final diff = now.difference(dt).inDays;
    if (diff == 0) return 'Last Night';
    if (diff == 1) return 'Yesterday';
    return '${dt.month}/${dt.day}';
  }
}
