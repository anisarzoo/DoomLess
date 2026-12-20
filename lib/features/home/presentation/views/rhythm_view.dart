import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:doomless/core/theme/color_tokens.dart';
import 'package:doomless/core/theme/text_styles.dart';
import 'package:doomless/core/database/doomless_database.dart';
import 'package:doomless/core/logging/app_logger.dart';
import 'package:doomless/features/settings/data/preferences_repository.dart';

/// Displays 7-day sleep wind-down consistency, circadian science context,
/// and the local nightly reflection journal.
class RhythmView extends ConsumerStatefulWidget {
  const RhythmView({super.key, this.bottomPadding = 96});

  final double bottomPadding;

  @override
  ConsumerState<RhythmView> createState() => _RhythmViewState();
}

class _RhythmViewState extends ConsumerState<RhythmView> {
  List<SleepLog> _logs = [];
  bool _isLoading = true;
  bool _hasError = false;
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
          _hasError = false;
        });
      }
    } catch (e) {
      appLogger.w('Failed to load sleep logs: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
          _hasError = true;
        });
      }
    }
  }

  DateTime _dateOnly(DateTime dt) => DateTime(dt.year, dt.month, dt.day);

  Map<DateTime, int> _minutesByDay() {
    final map = <DateTime, int>{};
    for (final log in _logs) {
      if (!log.success) continue;
      final day = _dateOnly(log.date);
      final current = map[day] ?? 0;
      if (log.windDownDurationMinutes > current) {
        map[day] = log.windDownDurationMinutes;
      }
    }
    return map;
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

    final today = _dateOnly(DateTime.now());
    final dayMap = _minutesByDay();

    int weeklySuccessNights = 0;
    for (int i = 0; i < 7; i++) {
      final d = today.subtract(Duration(days: i));
      if (dayMap.containsKey(d)) {
        weeklySuccessNights++;
      }
    }

    int totalMinutesAllTime = 0;
    for (final minutes in dayMap.values) {
      totalMinutesAllTime += minutes;
    }

    final avgMinutes = dayMap.isNotEmpty
        ? (totalMinutesAllTime / dayMap.length).round()
        : targetDuration;

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.fromLTRB(24, 12, 24, widget.bottomPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Sleep Rhythm',
                      style: TextStyles.fraunces(
                        fontSize: 26,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Consistency without streak pressure.',
                      style: TextStyles.dmSans(
                        fontSize: 14,
                        color: ColorTokens.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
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
                      Icons.bedtime_outlined,
                      size: 14,
                      color: ColorTokens.primaryAccent,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      weeklySuccessNights == 1
                          ? '1 night'
                          : '$weeklySuccessNights nights',
                      style: TextStyles.dmSans(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        height: 1.2,
                        color: ColorTokens.primaryAccent,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (_hasError) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: ColorTokens.danger.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: ColorTokens.danger.withValues(alpha: 0.35),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.error_outline_rounded,
                    color: ColorTokens.danger,
                    size: 18,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Could not load your local journal right now.',
                      style: TextStyles.dmSans(
                        fontSize: 13,
                        color: ColorTokens.textPrimary,
                        height: 1.4,
                      ),
                    ),
                  ),
                  TextButton(onPressed: _loadLogs, child: const Text('Retry')),
                ],
              ),
            ),
          ],
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: ColorTokens.surface,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: ColorTokens.surfaceBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Past 7 Days',
                      style: TextStyles.dmSans(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        height: 1.3,
                        color: ColorTokens.textPrimary,
                      ),
                    ),
                    Text(
                      'Avg: $avgMinutes min',
                      style: TextStyles.dmSans(
                        fontSize: 13,
                        color: ColorTokens.primaryAccent,
                        fontWeight: FontWeight.w600,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: _buildPast7DaysBars(today, dayMap),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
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
          GestureDetector(
            onTap: () =>
                setState(() => _isScienceExpanded = !_isScienceExpanded),
            child: Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: ColorTokens.surfaceSubtle,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: ColorTokens.surfaceBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: ColorTokens.primaryAccent.withValues(
                            alpha: 0.15,
                          ),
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
                          style: TextStyles.dmSans(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            height: 1.3,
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
                      'DoomLess applies a mathematical sigmoid curve rather than sudden lockouts. As bedtime nears, harsh screen light softens and warms, supporting your body’s natural melatonin rhythm.',
                      style: TextStyles.dmSans(
                        fontSize: 14,
                        color: ColorTokens.textSecondary,
                        height: 1.55,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Subtle scroll friction and quieter volume ceilings reduce late-night stimulation without locking you out of your phone.',
                      style: TextStyles.dmSans(
                        fontSize: 14,
                        color: ColorTokens.textSecondary,
                        height: 1.55,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'Nightly Journal',
            style: TextStyles.fraunces(
              fontSize: 20,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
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
                      Icons.bedtime_outlined,
                      size: 36,
                      color: ColorTokens.primaryAccent.withValues(alpha: 0.6),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Your first sleep reflection will appear tonight.',
                      style: TextStyles.dmSans(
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
            ..._logs.map(_buildJournalCard),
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
                  style: TextStyles.fraunces(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  title,
                  style: TextStyles.dmSans(
                    fontSize: 11,
                    color: ColorTokens.textSecondary,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildPast7DaysBars(DateTime today, Map<DateTime, int> dayMap) {
    const dayNames = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    final widgets = <Widget>[];

    for (int i = 6; i >= 0; i--) {
      final dayDate = today.subtract(Duration(days: i));
      final dayLabel = dayNames[dayDate.weekday - 1];
      final isToday = i == 0;
      final minutes = dayMap[dayDate] ?? 0;
      final hasLog = minutes > 0;
      final fraction = hasLog ? (minutes / 60.0).clamp(0.35, 1.0) : 0.2;
      final height = (fraction * 70).clamp(14.0, 70.0);

      widgets.add(
        Column(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            if (hasLog)
              Text(
                '${minutes}m',
                style: TextStyles.dmSans(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  height: 1.2,
                  color: ColorTokens.primaryAccent,
                ),
              )
            else
              const SizedBox(height: 12),
            const SizedBox(height: 4),
            Container(
              width: 24,
              height: 70,
              alignment: Alignment.bottomCenter,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 450),
                curve: Curves.easeInOutCubic,
                width: 20,
                height: height,
                decoration: BoxDecoration(
                  color: hasLog
                      ? (isToday
                            ? ColorTokens.primaryAccent
                            : ColorTokens.primaryAccent.withValues(alpha: 0.7))
                      : ColorTokens.surfaceSubtle,
                  borderRadius: BorderRadius.circular(6),
                  border: isToday && !hasLog
                      ? Border.all(
                          color: ColorTokens.primaryAccent.withValues(
                            alpha: 0.6,
                          ),
                          width: 1.5,
                        )
                      : null,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              dayLabel,
              style: TextStyles.dmSans(
                fontSize: 11,
                fontWeight: isToday ? FontWeight.w700 : FontWeight.w500,
                height: 1.2,
                color: isToday
                    ? ColorTokens.primaryAccent
                    : ColorTokens.textSecondary,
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
    final factors =
        log.factors
            ?.split(',')
            .map((f) => f.trim())
            .where((f) => f.isNotEmpty)
            .toList() ??
        [];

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
                style: TextStyles.dmSans(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  height: 1.3,
                  color: ColorTokens.textPrimary,
                ),
              ),
              if (log.windDownDurationMinutes > 0)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: ColorTokens.success.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '${log.windDownDurationMinutes}m wind-down',
                    style: TextStyles.dmSans(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      height: 1.2,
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
                  Icons.bedtime_outlined,
                  size: 14,
                  color: isFilled
                      ? ColorTokens.primaryAccent
                      : ColorTokens.textTertiary,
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
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: ColorTokens.surfaceSubtle,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: ColorTokens.surfaceBorder),
                  ),
                  child: Text(
                    tag,
                    style: TextStyles.dmSans(
                      fontSize: 11,
                      color: ColorTokens.textSecondary,
                      height: 1.3,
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
    final today = _dateOnly(DateTime.now());
    final logDay = _dateOnly(dt);
    final diff = today.difference(logDay).inDays;
    if (diff == 0) return 'Today';
    if (diff == 1) return 'Last Night';
    return '${dt.month}/${dt.day}';
  }
}
