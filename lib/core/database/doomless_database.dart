import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'doomless_database.g.dart';

class SleepLogs extends Table {
  IntColumn get id => integer().autoIncrement()();
  DateTimeColumn get date => dateTime()(); 
  IntColumn get windDownDurationMinutes => integer()();
  BoolColumn get success => boolean()();
  IntColumn get rating => integer().nullable()();
  TextColumn get factors => text().nullable()();
}

@DriftDatabase(tables: [SleepLogs])
class DoomLessDatabase extends _$DoomLessDatabase {
  DoomLessDatabase() : super(_openConnection());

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

  Future<int> insertSleepLog(SleepLogsCompanion log) => into(sleepLogs).insert(log);
  
  Future<bool> updateSleepLog(Insertable<SleepLog> log) => update(sleepLogs).replace(log);

  Future<List<SleepLog>> getAllLogs() =>
      (select(sleepLogs)..orderBy([(t) => OrderingTerm(expression: t.date, mode: OrderingMode.desc)])).get();
  
  Future<SleepLog?> getLatestLog() {
    return (select(sleepLogs)..orderBy([(t) => OrderingTerm(expression: t.date, mode: OrderingMode.desc)])..limit(1)).getSingleOrNull();
  }
}

QueryExecutor _openConnection() {
  return driftDatabase(name: 'doomless_db');
}

@Riverpod(keepAlive: true)
DoomLessDatabase doomlessDatabase(Ref ref) {
  return DoomLessDatabase();
}
