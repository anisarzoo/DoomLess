import 'dart:convert';
import 'package:drift/drift.dart';
import 'package:doomless/core/database/doomless_database.dart';
import 'package:doomless/features/settings/data/preferences_repository.dart';

/// Builds a portable JSON backup string from local Drift logs and settings.
Future<String> buildJournalBackupJson({
  required DoomLessDatabase db,
  required PreferencesRepository prefs,
}) async {
  final logs = await db.getAllLogs();
  final payload = {
    'app': 'DoomLess',
    'version': 2,
    'exportedAt': DateTime.now().toIso8601String(),
    'sunsetDurationMinutes': prefs.sunsetDurationMinutes,
    'curvePreset': prefs.curvePreset.id,
    'warmthTone': prefs.warmthTone.id,
    'maxDimPercent': prefs.maxDimPercent,
    'logs': logs
        .map(
          (l) => {
            'date': l.date.toIso8601String(),
            'windDownDurationMinutes': l.windDownDurationMinutes,
            'success': l.success,
            'rating': l.rating,
            'factors': l.factors,
          },
        )
        .toList(),
  };
  return const JsonEncoder.withIndent('  ').convert(payload);
}

/// Parses and imports JSON journal entries into [db], skipping duplicate days.
///
/// Returns the number of newly inserted rows.
Future<int> importJournalBackupJson({
  required String rawJson,
  required DoomLessDatabase db,
}) async {
  final decoded = jsonDecode(rawJson);
  if (decoded is! Map<String, dynamic>) {
    throw const FormatException('Expected a JSON object.');
  }
  final rawLogs = decoded['logs'];
  if (rawLogs is! List<dynamic>) {
    throw const FormatException('Missing logs array.');
  }

  final existing = await db.getAllLogs();
  final existingDays = existing
      .map((l) => '${l.date.year}-${l.date.month}-${l.date.day}')
      .toSet();

  var imported = 0;
  for (final item in rawLogs) {
    if (item is! Map<String, dynamic>) continue;
    final dateStr = item['date']?.toString();
    final parsedDate = dateStr != null ? DateTime.tryParse(dateStr) : null;
    if (parsedDate == null) continue;

    final dayKey = '${parsedDate.year}-${parsedDate.month}-${parsedDate.day}';
    if (existingDays.contains(dayKey)) continue;

    final duration = (item['windDownDurationMinutes'] as num?)?.toInt() ?? 0;
    final success = item['success'] as bool? ?? (duration > 0);
    final rating = (item['rating'] as num?)?.toInt();
    final factors = item['factors']?.toString();

    await db.insertSleepLog(
      SleepLogsCompanion.insert(
        date: parsedDate,
        windDownDurationMinutes: duration.clamp(0, 600),
        success: success,
        rating: Value(
          rating != null && rating >= 1 && rating <= 5 ? rating : null,
        ),
        factors: Value(factors != null && factors.isNotEmpty ? factors : null),
      ),
    );
    existingDays.add(dayKey);
    imported++;
  }
  return imported;
}

/// Drains any auto-logged nights written natively by Android `SunsetScheduler`
/// into the local Drift database, deduplicating by calendar date.
Future<int> syncPendingNativeAutoLogs({
  required DoomLessDatabase db,
  required PreferencesRepository prefs,
}) async {
  await prefs.reload();
  final pending = await prefs.consumePendingAutoLogs();
  if (pending.isEmpty) return 0;

  final existing = await db.getAllLogs();
  final existingDays = existing
      .map((l) => '${l.date.year}-${l.date.month}-${l.date.day}')
      .toSet();

  var inserted = 0;
  for (final entry in pending) {
    final d = entry.date;
    final dayKey = '${d.year}-${d.month}-${d.day}';
    if (existingDays.contains(dayKey)) continue;
    await db.insertSleepLog(
      SleepLogsCompanion.insert(
        date: d,
        windDownDurationMinutes: entry.minutes,
        success: true,
      ),
    );
    existingDays.add(dayKey);
    inserted++;
  }
  return inserted;
}
