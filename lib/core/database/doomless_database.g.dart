// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'doomless_database.dart';

// ignore_for_file: type=lint
class $SleepLogsTable extends SleepLogs
    with TableInfo<$SleepLogsTable, SleepLog> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SleepLogsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _dateMeta = const VerificationMeta('date');
  @override
  late final GeneratedColumn<DateTime> date = GeneratedColumn<DateTime>(
    'date',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _windDownDurationMinutesMeta =
      const VerificationMeta('windDownDurationMinutes');
  @override
  late final GeneratedColumn<int> windDownDurationMinutes =
      GeneratedColumn<int>(
        'wind_down_duration_minutes',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _successMeta = const VerificationMeta(
    'success',
  );
  @override
  late final GeneratedColumn<bool> success = GeneratedColumn<bool>(
    'success',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("success" IN (0, 1))',
    ),
  );
  static const VerificationMeta _ratingMeta = const VerificationMeta('rating');
  @override
  late final GeneratedColumn<int> rating = GeneratedColumn<int>(
    'rating',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _factorsMeta = const VerificationMeta(
    'factors',
  );
  @override
  late final GeneratedColumn<String> factors = GeneratedColumn<String>(
    'factors',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    date,
    windDownDurationMinutes,
    success,
    rating,
    factors,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sleep_logs';
  @override
  VerificationContext validateIntegrity(
    Insertable<SleepLog> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('date')) {
      context.handle(
        _dateMeta,
        date.isAcceptableOrUnknown(data['date']!, _dateMeta),
      );
    } else if (isInserting) {
      context.missing(_dateMeta);
    }
    if (data.containsKey('wind_down_duration_minutes')) {
      context.handle(
        _windDownDurationMinutesMeta,
        windDownDurationMinutes.isAcceptableOrUnknown(
          data['wind_down_duration_minutes']!,
          _windDownDurationMinutesMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_windDownDurationMinutesMeta);
    }
    if (data.containsKey('success')) {
      context.handle(
        _successMeta,
        success.isAcceptableOrUnknown(data['success']!, _successMeta),
      );
    } else if (isInserting) {
      context.missing(_successMeta);
    }
    if (data.containsKey('rating')) {
      context.handle(
        _ratingMeta,
        rating.isAcceptableOrUnknown(data['rating']!, _ratingMeta),
      );
    }
    if (data.containsKey('factors')) {
      context.handle(
        _factorsMeta,
        factors.isAcceptableOrUnknown(data['factors']!, _factorsMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SleepLog map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SleepLog(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      date: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}date'],
      )!,
      windDownDurationMinutes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}wind_down_duration_minutes'],
      )!,
      success: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}success'],
      )!,
      rating: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}rating'],
      ),
      factors: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}factors'],
      ),
    );
  }

  @override
  $SleepLogsTable createAlias(String alias) {
    return $SleepLogsTable(attachedDatabase, alias);
  }
}

class SleepLog extends DataClass implements Insertable<SleepLog> {
  final int id;
  final DateTime date;
  final int windDownDurationMinutes;
  final bool success;
  final int? rating;
  final String? factors;
  const SleepLog({
    required this.id,
    required this.date,
    required this.windDownDurationMinutes,
    required this.success,
    this.rating,
    this.factors,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['date'] = Variable<DateTime>(date);
    map['wind_down_duration_minutes'] = Variable<int>(windDownDurationMinutes);
    map['success'] = Variable<bool>(success);
    if (!nullToAbsent || rating != null) {
      map['rating'] = Variable<int>(rating);
    }
    if (!nullToAbsent || factors != null) {
      map['factors'] = Variable<String>(factors);
    }
    return map;
  }

  SleepLogsCompanion toCompanion(bool nullToAbsent) {
    return SleepLogsCompanion(
      id: Value(id),
      date: Value(date),
      windDownDurationMinutes: Value(windDownDurationMinutes),
      success: Value(success),
      rating: rating == null && nullToAbsent
          ? const Value.absent()
          : Value(rating),
      factors: factors == null && nullToAbsent
          ? const Value.absent()
          : Value(factors),
    );
  }

  factory SleepLog.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SleepLog(
      id: serializer.fromJson<int>(json['id']),
      date: serializer.fromJson<DateTime>(json['date']),
      windDownDurationMinutes: serializer.fromJson<int>(
        json['windDownDurationMinutes'],
      ),
      success: serializer.fromJson<bool>(json['success']),
      rating: serializer.fromJson<int?>(json['rating']),
      factors: serializer.fromJson<String?>(json['factors']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'date': serializer.toJson<DateTime>(date),
      'windDownDurationMinutes': serializer.toJson<int>(
        windDownDurationMinutes,
      ),
      'success': serializer.toJson<bool>(success),
      'rating': serializer.toJson<int?>(rating),
      'factors': serializer.toJson<String?>(factors),
    };
  }

  SleepLog copyWith({
    int? id,
    DateTime? date,
    int? windDownDurationMinutes,
    bool? success,
    Value<int?> rating = const Value.absent(),
    Value<String?> factors = const Value.absent(),
  }) => SleepLog(
    id: id ?? this.id,
    date: date ?? this.date,
    windDownDurationMinutes:
        windDownDurationMinutes ?? this.windDownDurationMinutes,
    success: success ?? this.success,
    rating: rating.present ? rating.value : this.rating,
    factors: factors.present ? factors.value : this.factors,
  );
  SleepLog copyWithCompanion(SleepLogsCompanion data) {
    return SleepLog(
      id: data.id.present ? data.id.value : this.id,
      date: data.date.present ? data.date.value : this.date,
      windDownDurationMinutes: data.windDownDurationMinutes.present
          ? data.windDownDurationMinutes.value
          : this.windDownDurationMinutes,
      success: data.success.present ? data.success.value : this.success,
      rating: data.rating.present ? data.rating.value : this.rating,
      factors: data.factors.present ? data.factors.value : this.factors,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SleepLog(')
          ..write('id: $id, ')
          ..write('date: $date, ')
          ..write('windDownDurationMinutes: $windDownDurationMinutes, ')
          ..write('success: $success, ')
          ..write('rating: $rating, ')
          ..write('factors: $factors')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, date, windDownDurationMinutes, success, rating, factors);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SleepLog &&
          other.id == this.id &&
          other.date == this.date &&
          other.windDownDurationMinutes == this.windDownDurationMinutes &&
          other.success == this.success &&
          other.rating == this.rating &&
          other.factors == this.factors);
}

class SleepLogsCompanion extends UpdateCompanion<SleepLog> {
  final Value<int> id;
  final Value<DateTime> date;
  final Value<int> windDownDurationMinutes;
  final Value<bool> success;
  final Value<int?> rating;
  final Value<String?> factors;
  const SleepLogsCompanion({
    this.id = const Value.absent(),
    this.date = const Value.absent(),
    this.windDownDurationMinutes = const Value.absent(),
    this.success = const Value.absent(),
    this.rating = const Value.absent(),
    this.factors = const Value.absent(),
  });
  SleepLogsCompanion.insert({
    this.id = const Value.absent(),
    required DateTime date,
    required int windDownDurationMinutes,
    required bool success,
    this.rating = const Value.absent(),
    this.factors = const Value.absent(),
  }) : date = Value(date),
       windDownDurationMinutes = Value(windDownDurationMinutes),
       success = Value(success);
  static Insertable<SleepLog> custom({
    Expression<int>? id,
    Expression<DateTime>? date,
    Expression<int>? windDownDurationMinutes,
    Expression<bool>? success,
    Expression<int>? rating,
    Expression<String>? factors,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (date != null) 'date': date,
      if (windDownDurationMinutes != null)
        'wind_down_duration_minutes': windDownDurationMinutes,
      if (success != null) 'success': success,
      if (rating != null) 'rating': rating,
      if (factors != null) 'factors': factors,
    });
  }

  SleepLogsCompanion copyWith({
    Value<int>? id,
    Value<DateTime>? date,
    Value<int>? windDownDurationMinutes,
    Value<bool>? success,
    Value<int?>? rating,
    Value<String?>? factors,
  }) {
    return SleepLogsCompanion(
      id: id ?? this.id,
      date: date ?? this.date,
      windDownDurationMinutes:
          windDownDurationMinutes ?? this.windDownDurationMinutes,
      success: success ?? this.success,
      rating: rating ?? this.rating,
      factors: factors ?? this.factors,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (date.present) {
      map['date'] = Variable<DateTime>(date.value);
    }
    if (windDownDurationMinutes.present) {
      map['wind_down_duration_minutes'] = Variable<int>(
        windDownDurationMinutes.value,
      );
    }
    if (success.present) {
      map['success'] = Variable<bool>(success.value);
    }
    if (rating.present) {
      map['rating'] = Variable<int>(rating.value);
    }
    if (factors.present) {
      map['factors'] = Variable<String>(factors.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SleepLogsCompanion(')
          ..write('id: $id, ')
          ..write('date: $date, ')
          ..write('windDownDurationMinutes: $windDownDurationMinutes, ')
          ..write('success: $success, ')
          ..write('rating: $rating, ')
          ..write('factors: $factors')
          ..write(')'))
        .toString();
  }
}

abstract class _$DoomLessDatabase extends GeneratedDatabase {
  _$DoomLessDatabase(QueryExecutor e) : super(e);
  $DoomLessDatabaseManager get managers => $DoomLessDatabaseManager(this);
  late final $SleepLogsTable sleepLogs = $SleepLogsTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [sleepLogs];
}

typedef $$SleepLogsTableCreateCompanionBuilder =
    SleepLogsCompanion Function({
      Value<int> id,
      required DateTime date,
      required int windDownDurationMinutes,
      required bool success,
      Value<int?> rating,
      Value<String?> factors,
    });
typedef $$SleepLogsTableUpdateCompanionBuilder =
    SleepLogsCompanion Function({
      Value<int> id,
      Value<DateTime> date,
      Value<int> windDownDurationMinutes,
      Value<bool> success,
      Value<int?> rating,
      Value<String?> factors,
    });

class $$SleepLogsTableFilterComposer
    extends Composer<_$DoomLessDatabase, $SleepLogsTable> {
  $$SleepLogsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get date => $composableBuilder(
    column: $table.date,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get windDownDurationMinutes => $composableBuilder(
    column: $table.windDownDurationMinutes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get success => $composableBuilder(
    column: $table.success,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get rating => $composableBuilder(
    column: $table.rating,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get factors => $composableBuilder(
    column: $table.factors,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SleepLogsTableOrderingComposer
    extends Composer<_$DoomLessDatabase, $SleepLogsTable> {
  $$SleepLogsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get date => $composableBuilder(
    column: $table.date,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get windDownDurationMinutes => $composableBuilder(
    column: $table.windDownDurationMinutes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get success => $composableBuilder(
    column: $table.success,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get rating => $composableBuilder(
    column: $table.rating,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get factors => $composableBuilder(
    column: $table.factors,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SleepLogsTableAnnotationComposer
    extends Composer<_$DoomLessDatabase, $SleepLogsTable> {
  $$SleepLogsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<DateTime> get date =>
      $composableBuilder(column: $table.date, builder: (column) => column);

  GeneratedColumn<int> get windDownDurationMinutes => $composableBuilder(
    column: $table.windDownDurationMinutes,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get success =>
      $composableBuilder(column: $table.success, builder: (column) => column);

  GeneratedColumn<int> get rating =>
      $composableBuilder(column: $table.rating, builder: (column) => column);

  GeneratedColumn<String> get factors =>
      $composableBuilder(column: $table.factors, builder: (column) => column);
}

class $$SleepLogsTableTableManager
    extends
        RootTableManager<
          _$DoomLessDatabase,
          $SleepLogsTable,
          SleepLog,
          $$SleepLogsTableFilterComposer,
          $$SleepLogsTableOrderingComposer,
          $$SleepLogsTableAnnotationComposer,
          $$SleepLogsTableCreateCompanionBuilder,
          $$SleepLogsTableUpdateCompanionBuilder,
          (
            SleepLog,
            BaseReferences<_$DoomLessDatabase, $SleepLogsTable, SleepLog>,
          ),
          SleepLog,
          PrefetchHooks Function()
        > {
  $$SleepLogsTableTableManager(_$DoomLessDatabase db, $SleepLogsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SleepLogsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SleepLogsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SleepLogsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<DateTime> date = const Value.absent(),
                Value<int> windDownDurationMinutes = const Value.absent(),
                Value<bool> success = const Value.absent(),
                Value<int?> rating = const Value.absent(),
                Value<String?> factors = const Value.absent(),
              }) => SleepLogsCompanion(
                id: id,
                date: date,
                windDownDurationMinutes: windDownDurationMinutes,
                success: success,
                rating: rating,
                factors: factors,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required DateTime date,
                required int windDownDurationMinutes,
                required bool success,
                Value<int?> rating = const Value.absent(),
                Value<String?> factors = const Value.absent(),
              }) => SleepLogsCompanion.insert(
                id: id,
                date: date,
                windDownDurationMinutes: windDownDurationMinutes,
                success: success,
                rating: rating,
                factors: factors,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SleepLogsTableProcessedTableManager =
    ProcessedTableManager<
      _$DoomLessDatabase,
      $SleepLogsTable,
      SleepLog,
      $$SleepLogsTableFilterComposer,
      $$SleepLogsTableOrderingComposer,
      $$SleepLogsTableAnnotationComposer,
      $$SleepLogsTableCreateCompanionBuilder,
      $$SleepLogsTableUpdateCompanionBuilder,
      (SleepLog, BaseReferences<_$DoomLessDatabase, $SleepLogsTable, SleepLog>),
      SleepLog,
      PrefetchHooks Function()
    >;

class $DoomLessDatabaseManager {
  final _$DoomLessDatabase _db;
  $DoomLessDatabaseManager(this._db);
  $$SleepLogsTableTableManager get sleepLogs =>
      $$SleepLogsTableTableManager(_db, _db.sleepLogs);
}

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Provides the keep-alive [DoomLessDatabase] instance and disposes it cleanly.

@ProviderFor(doomlessDatabase)
final doomlessDatabaseProvider = DoomlessDatabaseProvider._();

/// Provides the keep-alive [DoomLessDatabase] instance and disposes it cleanly.

final class DoomlessDatabaseProvider
    extends
        $FunctionalProvider<
          DoomLessDatabase,
          DoomLessDatabase,
          DoomLessDatabase
        >
    with $Provider<DoomLessDatabase> {
  /// Provides the keep-alive [DoomLessDatabase] instance and disposes it cleanly.
  DoomlessDatabaseProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'doomlessDatabaseProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$doomlessDatabaseHash();

  @$internal
  @override
  $ProviderElement<DoomLessDatabase> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  DoomLessDatabase create(Ref ref) {
    return doomlessDatabase(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DoomLessDatabase value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DoomLessDatabase>(value),
    );
  }
}

String _$doomlessDatabaseHash() => r'd0a859acca31d17791de8a5fb0eedd81ef25d64a';
