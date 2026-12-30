import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'doomless_database.g.dart';

/// Persistent local record of an evening wind-down session and morning check-in.
class SleepLogs extends Table {
  IntColumn get id => integer().autoIncrement()();
  DateTimeColumn get date => dateTime()();
  IntColumn get windDownDurationMinutes => integer()();
  BoolColumn get success => boolean()();
  IntColumn get rating => integer().nullable()();
  TextColumn get factors => text().nullable()();
}

/// On-device SQLite database powered by Drift.
@DriftDatabase(tables: [SleepLogs])
class DoomLessDatabase extends _$DoomLessDatabase {
  DoomLessDatabase([QueryExecutor? executor])
    : super(executor ?? _openConnection());

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (Migrator m) async {
      await m.createAll();
    },
    onUpgrade: (Migrator m, int from, int to) async {
      if (from < 2) {
        await m.addColumn(sleepLogs, sleepLogs.rating);
        await m.addColumn(sleepLogs, sleepLogs.factors);
      }
    },
  );

  /// Inserts a new sleep log row and returns its auto-incremented ID.
  Future<int> insertSleepLog(SleepLogsCompanion log) =>
      into(sleepLogs).insert(log);

  /// Replaces an existing sleep log row matching its primary key.
  Future<bool> updateSleepLog(Insertable<SleepLog> log) =>
      update(sleepLogs).replace(log);

  /// Returns all sleep logs ordered newest first.
  Future<List<SleepLog>> getAllLogs() =>
      (select(sleepLogs)..orderBy([
            (t) => OrderingTerm(expression: t.date, mode: OrderingMode.desc),
          ]))
          .get();

  /// Returns the single most recent sleep log, or null if empty.
  Future<SleepLog?> getLatestLog() {
    return (select(sleepLogs)
          ..orderBy([
            (t) => OrderingTerm(expression: t.date, mode: OrderingMode.desc),
          ])
          ..limit(1))
        .getSingleOrNull();
  }

  /// Returns the most recent sleep log recorded on or after [cutoff].
  Future<SleepLog?> getLatestLogSince(DateTime cutoff) {
    return (select(sleepLogs)
          ..where((t) => t.date.isBiggerOrEqualValue(cutoff))
          ..orderBy([
            (t) => OrderingTerm(expression: t.date, mode: OrderingMode.desc),
          ])
          ..limit(1))
        .getSingleOrNull();
  }

  /// Deletes a single sleep log entry by its primary key [id].
  Future<int> deleteSleepLog(int id) =>
      (delete(sleepLogs)..where((t) => t.id.equals(id))).go();

  /// Deletes all recorded sleep logs from local storage.
  Future<int> deleteAllLogs() => delete(sleepLogs).go();
}

QueryExecutor _openConnection() {
  return driftDatabase(name: 'doomless_db');
}

/// Provides the keep-alive [DoomLessDatabase] instance and disposes it cleanly.
@Riverpod(keepAlive: true)
DoomLessDatabase doomlessDatabase(Ref ref) {
  final db = DoomLessDatabase();
  ref.onDispose(db.close);
  return db;
}
