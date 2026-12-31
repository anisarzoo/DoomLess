import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:doomless/core/theme/color_tokens.dart';
import 'package:doomless/core/theme/editorial_widgets.dart';
import 'package:doomless/core/theme/text_styles.dart';
import 'package:doomless/core/widgets/doomless_owl.dart';
import 'package:doomless/core/database/doomless_database.dart';
import 'package:doomless/core/logging/app_logger.dart';
import 'package:doomless/features/morning_reflection/presentation/morning_reflection_screen.dart';
import 'package:doomless/features/settings/data/preferences_repository.dart';
import '../../domain/sleep_insights.dart';

/// Editorial sleep rhythm hub with dusk column chart, open stat pair,
/// circadian science accordion, and hairline-grouped journal feed.
class RhythmView extends ConsumerStatefulWidget {
  const RhythmView({super.key, this.bottomPadding = 104});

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
    ref.listen<int>(preferencesRevisionProvider, (prev, next) {
      if (prev != next) _loadLogs();
    });

    if (_isLoading) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(40),
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: ColorTokens.primaryAccent,
          ),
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
    final topInsight = computeTopSleepInsight(_logs);
    final factorBreakdowns = computeFactorBreakdowns(_logs);
    int thirtyDayCount = 0;
    for (int i = 0; i < 30; i++) {
      if (dayMap.containsKey(today.subtract(Duration(days: i)))) {
        thirtyDayCount++;
      }
    }

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.fromLTRB(24, 10, 24, widget.bottomPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Sleep Rhythm',
                      style: TextStyles.fraunces(
                        fontSize: 30,
                        fontWeight: FontWeight.w400,
                        letterSpacing: -0.6,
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
                  color: ColorTokens.primaryAccent.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(
                  weeklySuccessNights == 1
                      ? '1 night'
                      : '$weeklySuccessNights nights',
                  style: TextStyles.dmSans(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: ColorTokens.champagne,
                    tabular: true,
                    height: 1.2,
                  ),
                ),
              ),
            ],
          ),
          if (_hasError) ...[
            const SizedBox(height: 18),
            TonalSurface(
              color: ColorTokens.danger.withValues(alpha: 0.1),
              radius: 18,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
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
                      ),
                    ),
                  ),
                  TextButton(onPressed: _loadLogs, child: const Text('Retry')),
                ],
              ),
            ),
          ],
          const SizedBox(height: 24),
          TonalSurface(
            radius: 26,
            padding: const EdgeInsets.fromLTRB(22, 22, 22, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const EyebrowLabel('Past 7 Days', padding: EdgeInsets.zero),
                    Text(
                      'avg ${avgMinutes}m',
                      style: TextStyles.dmSans(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: ColorTokens.primaryAccent,
                        tabular: true,
                        height: 1.2,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: _buildPast7DaysBars(today, dayMap),
                ),
                const SizedBox(height: 18),
                const HairlineDivider(),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: _buildOpenStat(
                        label: 'WIND-DOWN AVG',
                        value: '${avgMinutes}m',
                      ),
                    ),
                    Container(
                      width: 0.6,
                      height: 36,
                      color: ColorTokens.hairline,
                    ),
                    Expanded(
                      child: _buildOpenStat(
                        label: 'TOTAL REST TIME',
                        value: '${totalMinutesAllTime}m',
                        alignEnd: true,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          TonalSurface(
            radius: 22,
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const EyebrowLabel(
                      '30-Day Calm Rhythm',
                      padding: EdgeInsets.zero,
                    ),
                    Text(
                      '$thirtyDayCount of 30',
                      style: TextStyles.dmSans(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: ColorTokens.textSecondary,
                        tabular: true,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                _build30DayCalmStrip(today, dayMap),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (topInsight != null) ...[
            TonalSurface(
              color: ColorTokens.primaryAccent.withValues(alpha: 0.08),
              radius: 22,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 2),
                    child: Icon(
                      Icons.insights_rounded,
                      color: ColorTokens.primaryAccent,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const EyebrowLabel(
                          'Gentle Pattern',
                          padding: EdgeInsets.only(bottom: 4),
                        ),
                        Text(
                          topInsight.summary,
                          style: TextStyles.dmSans(
                            fontSize: 13,
                            color: ColorTokens.champagne,
                            height: 1.45,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],
          if (factorBreakdowns.isNotEmpty) ...[
            TonalSurface(
              radius: 22,
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const EyebrowLabel(
                    'Evening Habits',
                    padding: EdgeInsets.only(bottom: 10),
                  ),
                  ...List.generate(
                    factorBreakdowns.length > 5 ? 5 : factorBreakdowns.length,
                    (i) {
                      final item = factorBreakdowns[i];
                      final fillFraction = ((item.averageRating ?? 0) / 5.0)
                          .clamp(0.0, 1.0);
                      return Padding(
                        padding: EdgeInsets.only(bottom: i < 4 ? 10 : 0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    item.factor,
                                    style: TextStyles.dmSans(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w500,
                                      color: ColorTokens.textPrimary,
                                    ),
                                  ),
                                ),
                                Text(
                                  item.averageRating != null
                                      ? '${item.averageRating!.toStringAsFixed(1)} • ${item.count}×'
                                      : '${item.count}×',
                                  style: TextStyles.dmSans(
                                    fontSize: 12,
                                    color: ColorTokens.textTertiary,
                                    tabular: true,
                                  ),
                                ),
                              ],
                            ),
                            if (item.averageRating != null) ...[
                              const SizedBox(height: 6),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(4),
                                child: LinearProgressIndicator(
                                  value: fillFraction,
                                  minHeight: 5,
                                  backgroundColor: ColorTokens.surfaceElevated,
                                  valueColor:
                                      const AlwaysStoppedAnimation<Color>(
                                        ColorTokens.primaryAccent,
                                      ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],
          TonalSurface(
            color: ColorTokens.surfaceSubtle,
            radius: 22,
            child: InkWell(
              onTap: () =>
                  setState(() => _isScienceExpanded = !_isScienceExpanded),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 16,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.auto_awesome_outlined,
                          color: ColorTokens.primaryAccent,
                          size: 18,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'The Science of Soft Wind-Downs',
                            style: TextStyles.dmSans(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: ColorTokens.textPrimary,
                            ),
                          ),
                        ),
                        Icon(
                          _isScienceExpanded
                              ? Icons.keyboard_arrow_up_rounded
                              : Icons.keyboard_arrow_down_rounded,
                          color: ColorTokens.textTertiary,
                          size: 20,
                        ),
                      ],
                    ),
                    if (_isScienceExpanded) ...[
                      const SizedBox(height: 14),
                      const HairlineDivider(),
                      const SizedBox(height: 14),
                      Text(
                        'DoomLess follows a normalized sigmoid curve rather than abrupt lockouts. As bedtime nears, harsh light softens and warms to support natural melatonin onset.',
                        style: TextStyles.dmSans(
                          fontSize: 13,
                          color: ColorTokens.textSecondary,
                          height: 1.55,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Gentle tactile cues and quieter volume ceilings reduce late-night stimulation without locking you out of your phone.',
                        style: TextStyles.dmSans(
                          fontSize: 13,
                          color: ColorTokens.textSecondary,
                          height: 1.55,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 28),
          Row(
            children: [
              const Expanded(
                child: EyebrowLabel(
                  'Nightly Journal',
                  padding: EdgeInsets.zero,
                ),
              ),
              const SizedBox(width: 12),
              Flexible(
                child: GestureDetector(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    Navigator.of(context).push(
                      PageRouteBuilder(
                        pageBuilder: (_, _, _) =>
                            const MorningReflectionScreen(),
                        transitionsBuilder: (_, animation, _, child) =>
                            FadeTransition(opacity: animation, child: child),
                      ),
                    );
                  },
                  child: Text(
                    'Reflect on last night',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyles.dmSans(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: ColorTokens.primaryAccent,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (_logs.isEmpty)
            TonalSurface(
              radius: 26,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 30),
              child: Center(
                child: Column(
                  children: [
                    const DoomLessOwl(mood: OwlMood.reading, size: 108),
                    const SizedBox(height: 12),
                    Text(
                      'A quiet page awaits tonight.',
                      style: TextStyles.fraunces(
                        fontSize: 18,
                        fontWeight: FontWeight.w400,
                        color: ColorTokens.champagne,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Your first sleep reflection will appear here after bedtime.',
                      style: TextStyles.dmSans(
                        fontSize: 13,
                        color: ColorTokens.textTertiary,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            )
          else
            TonalSurface(
              radius: 24,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              child: Column(
                children: List.generate(_logs.length, (i) {
                  final log = _logs[i];
                  return Column(
                    children: [
                      Dismissible(
                        key: ValueKey('sleep_log_${log.id}'),
                        direction: DismissDirection.endToStart,
                        background: Container(
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.only(right: 16),
                          decoration: BoxDecoration(
                            color: ColorTokens.danger.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Icon(
                            Icons.delete_outline_rounded,
                            color: ColorTokens.danger,
                            size: 20,
                          ),
                        ),
                        onDismissed: (_) => _deleteLogWithUndo(log),
                        child: _buildJournalRow(log),
                      ),
                      if (i < _logs.length - 1) const HairlineDivider(),
                    ],
                  );
                }),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildOpenStat({
    required String label,
    required String value,
    bool alignEnd = false,
  }) {
    return Column(
      crossAxisAlignment: alignEnd
          ? CrossAxisAlignment.end
          : CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyles.dmSans(
            fontSize: 10,
            fontWeight: FontWeight.w600,
            letterSpacing: 1.5,
            color: ColorTokens.textTertiary,
            height: 1.2,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyles.fraunces(
            fontSize: 26,
            fontWeight: FontWeight.w300,
            color: ColorTokens.champagne,
            tabular: true,
          ),
        ),
      ],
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
      final fraction = hasLog ? (minutes / 60.0).clamp(0.35, 1.0) : 0.16;
      final height = (fraction * 78).clamp(12.0, 78.0);

      widgets.add(
        Column(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            if (hasLog)
              Text(
                '${minutes}m',
                style: TextStyles.dmSans(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: ColorTokens.champagne,
                  tabular: true,
                  height: 1.2,
                ),
              )
            else
              const SizedBox(height: 12),
            const SizedBox(height: 6),
            Container(
              width: 24,
              height: 78,
              alignment: Alignment.bottomCenter,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 450),
                curve: Curves.easeInOutCubic,
                width: 14,
                height: height,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(7),
                  gradient: hasLog
                      ? LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: isToday
                              ? const [
                                  ColorTokens.champagne,
                                  ColorTokens.primaryAccent,
                                ]
                              : [
                                  ColorTokens.primaryAccent.withValues(
                                    alpha: 0.78,
                                  ),
                                  ColorTokens.secondaryAccent.withValues(
                                    alpha: 0.55,
                                  ),
                                ],
                        )
                      : null,
                  color: hasLog ? null : ColorTokens.surfaceElevated,
                  border: isToday && !hasLog
                      ? Border.all(
                          color: ColorTokens.primaryAccent.withValues(
                            alpha: 0.5,
                          ),
                          width: 1,
                        )
                      : null,
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              dayLabel,
              style: TextStyles.dmSans(
                fontSize: 11,
                fontWeight: isToday ? FontWeight.w600 : FontWeight.w400,
                height: 1.2,
                color: isToday
                    ? ColorTokens.champagne
                    : ColorTokens.textTertiary,
              ),
            ),
          ],
        ),
      );
    }
    return widgets;
  }

  Widget _build30DayCalmStrip(DateTime today, Map<DateTime, int> dayMap) {
    // 3 rows × 10 days, oldest left → today bottom-right
    return LayoutBuilder(
      builder: (context, constraints) {
        const cols = 10;
        const gap = 8.0;
        final cellSize = ((constraints.maxWidth - (cols - 1) * gap) / cols)
            .clamp(12.0, 26.0);
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: List.generate(30, (index) {
            final daysAgo = 29 - index;
            final dayDate = today.subtract(Duration(days: daysAgo));
            final mins = dayMap[dayDate] ?? 0;
            final isToday = daysAgo == 0;
            final hasLog = mins > 0;
            final alpha = hasLog
                ? (0.45 + (mins / 60.0) * 0.50).clamp(0.45, 0.95)
                : 1.0;

            return Tooltip(
              message: hasLog
                  ? '${dayDate.month}/${dayDate.day} • ${mins}m'
                  : '${dayDate.month}/${dayDate.day}',
              child: Container(
                width: cellSize,
                height: cellSize,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(cellSize * 0.34),
                  color: hasLog
                      ? ColorTokens.primaryAccent.withValues(alpha: alpha)
                      : ColorTokens.surfaceElevated,
                  border: isToday
                      ? Border.all(
                          color: hasLog
                              ? ColorTokens.champagne
                              : ColorTokens.primaryAccent.withValues(
                                  alpha: 0.55,
                                ),
                          width: 1.2,
                        )
                      : null,
                ),
              ),
            );
          }),
        );
      },
    );
  }

  Future<void> _deleteLogWithUndo(SleepLog log) async {
    final db = ref.read(doomlessDatabaseProvider);
    setState(() => _logs = _logs.where((l) => l.id != log.id).toList());
    await db.deleteSleepLog(log.id);
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger.clearSnackBars();
    messenger.showSnackBar(
      SnackBar(
        backgroundColor: ColorTokens.surfaceElevated,
        content: Text(
          'Removed entry for ${_formatDate(log.date)}.',
          style: TextStyles.dmSans(fontSize: 13, color: ColorTokens.champagne),
        ),
        action: SnackBarAction(
          label: 'Undo',
          textColor: ColorTokens.primaryAccent,
          onPressed: () async {
            await db.insertSleepLog(
              SleepLogsCompanion.insert(
                date: log.date,
                windDownDurationMinutes: log.windDownDurationMinutes,
                success: log.success,
                rating: Value(log.rating),
                factors: Value(log.factors),
              ),
            );
            await _loadLogs();
          },
        ),
      ),
    );
  }

  Widget _buildJournalRow(SleepLog log) {
    final dateStr = _formatDate(log.date);
    final rating = log.rating ?? 0;
    final factors =
        log.factors
            ?.split(',')
            .map((f) => f.trim())
            .where((f) => f.isNotEmpty)
            .toList() ??
        [];

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  dateStr,
                  style: TextStyles.fraunces(
                    fontSize: 17,
                    fontWeight: FontWeight.w400,
                    color: ColorTokens.textPrimary,
                  ),
                ),
              ),
              if (log.windDownDurationMinutes > 0)
                Text(
                  '${log.windDownDurationMinutes}m',
                  style: TextStyles.dmSans(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: ColorTokens.success,
                    tabular: true,
                    height: 1.2,
                  ),
                ),
            ],
          ),
          if (rating > 0) ...[
            const SizedBox(height: 6),
            Row(
              children: List.generate(5, (index) {
                final isFilled = index < rating;
                return Padding(
                  padding: const EdgeInsets.only(right: 4),
                  child: Icon(
                    Icons.bedtime_outlined,
                    size: 13,
                    color: isFilled
                        ? ColorTokens.primaryAccent
                        : ColorTokens.textTertiary.withValues(alpha: 0.4),
                  ),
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
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: ColorTokens.surfaceSubtle,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    tag,
                    style: TextStyles.dmSans(
                      fontSize: 11,
                      color: ColorTokens.textSecondary,
                      height: 1.2,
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
