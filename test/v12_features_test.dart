import 'dart:convert';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:doomless/core/constants/sunset_math.dart';
import 'package:doomless/core/database/doomless_database.dart';
import 'package:doomless/core/theme/app_theme.dart';
import 'package:doomless/core/widgets/doomless_owl.dart';
import 'package:doomless/features/home/domain/sleep_insights.dart';
import 'package:doomless/features/home/presentation/dashboard_screen.dart';
import 'package:doomless/features/home/presentation/views/rhythm_view.dart';
import 'package:doomless/features/morning_reflection/presentation/morning_reflection_screen.dart';
import 'package:doomless/features/onboarding/presentation/welcome_screen.dart';
import 'package:doomless/features/settings/data/journal_backup.dart';
import 'package:doomless/features/settings/data/preferences_repository.dart';
import 'package:doomless/features/settings/presentation/settings_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('WarmthTone & maxDimPercentInt', () {
    test('WarmthTone.fromId resolves presets and falls back to amber', () {
      expect(WarmthTone.fromId('candlelight'), equals(WarmthTone.candlelight));
      expect(WarmthTone.fromId('ember_red'), equals(WarmthTone.emberRed));
      expect(WarmthTone.fromId('invalid'), equals(WarmthTone.amber));
    });

    test(
      'maxDimPercent persists as integer percentage maxDimPercentInt',
      () async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final repo = PreferencesRepository(prefs);

        expect(repo.maxDimPercent, equals(0.70));

        await repo.setMaxDimPercent(0.55);
        expect(prefs.getInt('maxDimPercentInt'), equals(55));
        expect(repo.maxDimPercent, closeTo(0.55, 0.001));

        await repo.setMaxDimPercent(0.05);
        expect(prefs.getInt('maxDimPercentInt'), equals(20));
        expect(repo.maxDimPercent, closeTo(0.20, 0.001));

        await repo.setMaxDimPercent(0.99);
        expect(prefs.getInt('maxDimPercentInt'), equals(85));
        expect(repo.maxDimPercent, closeTo(0.85, 0.001));
      },
    );
  });

  group('Countdown & Snooze', () {
    test(
      'minutesUntilSunsetStart handles before, inside, and midnight wrap',
      () {
        final beforeWindow = DateTime(2026, 12, 30, 20, 0);
        expect(
          SunsetMath.minutesUntilSunsetStart(
            now: beforeWindow,
            bedtimeHour: 23,
            bedtimeMinute: 0,
            sunsetDurationMinutes: 45,
          ),
          equals(135),
        );

        final insideWindow = DateTime(2026, 12, 30, 22, 30);
        expect(
          SunsetMath.minutesUntilSunsetStart(
            now: insideWindow,
            bedtimeHour: 23,
            bedtimeMinute: 0,
            sunsetDurationMinutes: 45,
          ),
          isNull,
        );

        expect(SunsetMath.formatCountdown(135), equals('2h 15m'));
        expect(SunsetMath.formatCountdown(120), equals('2h'));
        expect(SunsetMath.formatCountdown(42), equals('42m'));
        expect(SunsetMath.formatCountdown(0), equals('1m'));
      },
    );

    test('Snooze sets expiry and is cleared by startManualSunset', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final repo = PreferencesRepository(prefs);

      await repo.snoozeForMinutes(15);
      expect(repo.isSnoozedNow(), isTrue);
      expect(repo.snoozeRemainingMinutes(), inInclusiveRange(1, 15));

      await repo.startManualSunset();
      expect(repo.isSnoozedNow(), isFalse);
      expect(repo.isManualSunsetActive, isTrue);
    });
  });

  group('Journal backup, import & native auto-log sync', () {
    test(
      'Exports and imports JSON while skipping duplicate calendar days',
      () async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final repo = PreferencesRepository(prefs);
        await repo.setWarmthTone(WarmthTone.emberRed);
        await repo.setMaxDimPercent(0.60);

        final sourceDb = DoomLessDatabase(NativeDatabase.memory());
        addTearDown(sourceDb.close);
        await sourceDb.insertSleepLog(
          SleepLogsCompanion.insert(
            date: DateTime(2026, 12, 20),
            windDownDurationMinutes: 45,
            success: true,
          ),
        );
        await sourceDb.insertSleepLog(
          SleepLogsCompanion.insert(
            date: DateTime(2026, 12, 21),
            windDownDurationMinutes: 30,
            success: true,
          ),
        );

        final jsonStr = await buildJournalBackupJson(db: sourceDb, prefs: repo);
        final parsed = jsonDecode(jsonStr) as Map<String, dynamic>;
        expect(parsed['warmthTone'], equals('ember_red'));
        expect(parsed['maxDimPercent'], closeTo(0.60, 0.001));

        final targetDb = DoomLessDatabase(NativeDatabase.memory());
        addTearDown(targetDb.close);
        await targetDb.insertSleepLog(
          SleepLogsCompanion.insert(
            date: DateTime(2026, 12, 20, 23, 0),
            windDownDurationMinutes: 50,
            success: true,
          ),
        );

        final importedCount = await importJournalBackupJson(
          rawJson: jsonStr,
          db: targetDb,
        );
        expect(importedCount, equals(1));
        final allLogs = await targetDb.getAllLogs();
        expect(allLogs.length, equals(2));

        await expectLater(
          importJournalBackupJson(rawJson: '[]', db: targetDb),
          throwsFormatException,
        );
      },
    );

    test(
      'syncPendingNativeAutoLogs drains CSV and deduplicates days',
      () async {
        SharedPreferences.setMockInitialValues({
          'pendingAutoLogsCsv': '2026-12-22:45,2026-12-23:60',
        });
        final prefs = await SharedPreferences.getInstance();
        final repo = PreferencesRepository(prefs);
        final db = DoomLessDatabase(NativeDatabase.memory());
        addTearDown(db.close);

        await db.insertSleepLog(
          SleepLogsCompanion.insert(
            date: DateTime(2026, 12, 22, 22, 0),
            windDownDurationMinutes: 40,
            success: true,
          ),
        );

        final inserted = await syncPendingNativeAutoLogs(db: db, prefs: repo);
        expect(inserted, equals(1));
        expect(prefs.getString('pendingAutoLogsCsv'), isNull);

        final logs = await db.getAllLogs();
        expect(logs.length, equals(2));
      },
    );
  });

  group('computeFactorBreakdowns', () {
    test('Sorts tags by average rating descending then count', () {
      final logs = [
        SleepLog(
          id: 1,
          date: DateTime(2026, 12, 1),
          windDownDurationMinutes: 45,
          success: true,
          rating: 5,
          factors: 'Reading, Tea',
        ),
        SleepLog(
          id: 2,
          date: DateTime(2026, 12, 2),
          windDownDurationMinutes: 45,
          success: true,
          rating: 4,
          factors: 'Tea',
        ),
        SleepLog(
          id: 3,
          date: DateTime(2026, 12, 3),
          windDownDurationMinutes: 30,
          success: true,
          rating: 2,
          factors: 'Late coffee',
        ),
      ];

      final breakdown = computeFactorBreakdowns(logs);
      expect(breakdown.map((e) => e.factor).toList(), [
        'Reading',
        'Tea',
        'Late coffee',
      ]);
      expect(breakdown[1].count, equals(2));
      expect(breakdown[1].averageRating, closeTo(4.5, 0.001));
    });
  });

  group('v1.2 UI & full flow widget tests', () {
    setUp(() {
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(
        const MethodChannel('com.doomless.app/accessibility'),
        (call) async {
          if (call.method == 'isAccessibilityEnabled') return false;
          return null;
        },
      );
      messenger.setMockMethodCallHandler(
        const MethodChannel('com.doomless.app/sunset_engine'),
        (call) async {
          if (call.method == 'isDeviceCharging') return false;
          return null;
        },
      );
    });

    tearDown(() {
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(
        const MethodChannel('com.doomless.app/accessibility'),
        null,
      );
      messenger.setMockMethodCallHandler(
        const MethodChannel('com.doomless.app/sunset_engine'),
        null,
      );
    });

    testWidgets('Onboarding transitions Welcome -> Bedtime -> Permissions', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.625;
      addTearDown(tester.view.reset);

      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final db = DoomLessDatabase(NativeDatabase.memory());
      addTearDown(db.close);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            doomlessDatabaseProvider.overrideWithValue(db),
          ],
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            home: const WelcomeScreen(),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 600));
      await tester.ensureVisible(find.text('Get Started'));
      await tester.tap(find.text('Get Started'));
      await tester.pumpAndSettle();
      expect(find.text('When do you want\nto sleep?'), findsOneWidget);

      await tester.ensureVisible(find.text('Continue'));
      await tester.tap(find.text('Continue'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.text('Enable Permission'), findsOneWidget);
    });

    testWidgets(
      'Dashboard allows permission-free 30s Demo preview and shows Snooze pills when active',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 2.625;
        addTearDown(tester.view.reset);

        final now = DateTime.now();
        SharedPreferences.setMockInitialValues({
          'onboardingComplete': true,
          'bedtimeHour': (now.hour + 3) % 24,
          'bedtimeMinute': 0,
        });
        final prefs = await SharedPreferences.getInstance();
        final db = DoomLessDatabase(NativeDatabase.memory());
        addTearDown(db.close);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              sharedPreferencesProvider.overrideWithValue(prefs),
              doomlessDatabaseProvider.overrideWithValue(db),
            ],
            child: MaterialApp(
              theme: AppTheme.darkTheme,
              home: const DashboardScreen(),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 300));

        expect(find.textContaining('Starts in'), findsOneWidget);
        expect(find.text('Enable Screen Dimming'), findsOneWidget);

        await tester.ensureVisible(find.byType(Slider));
        await tester.drag(find.byType(Slider), const Offset(120, 0));
        await tester.pump(const Duration(milliseconds: 300));
        expect(
          find.text('In-app preview • Enable Accessibility for all apps'),
          findsOneWidget,
        );

        await tester.ensureVisible(find.text('Done'));
        await tester.tap(find.text('Done'));
        await tester.pump(const Duration(milliseconds: 200));

        // Simulate active manual sunset to verify Snooze 15m -> Resume Now
        await prefs.setBool('isManualSunsetActive', true);
        await prefs.setInt(
          'manualSunsetStartTime',
          now.subtract(const Duration(minutes: 20)).millisecondsSinceEpoch,
        );
        await tester.pumpWidget(
          ProviderScope(
            key: UniqueKey(),
            overrides: [
              sharedPreferencesProvider.overrideWithValue(prefs),
              doomlessDatabaseProvider.overrideWithValue(db),
            ],
            child: MaterialApp(
              theme: AppTheme.darkTheme,
              home: const DashboardScreen(),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 200));
        expect(find.text('Snooze 15m'), findsOneWidget);

        await tester.ensureVisible(find.text('Snooze 15m'));
        await tester.tap(find.text('Snooze 15m'));
        await tester.pump(const Duration(milliseconds: 200));
        expect(find.text('Resume Now'), findsAtLeastNWidgets(1));
      },
    );

    testWidgets(
      'SettingsScreen renders warmth tones, dim floor, morning check-in, soften earlier, and import JSON',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final db = DoomLessDatabase(NativeDatabase.memory());
        addTearDown(db.close);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              sharedPreferencesProvider.overrideWithValue(prefs),
              doomlessDatabaseProvider.overrideWithValue(db),
            ],
            child: MaterialApp(
              theme: AppTheme.darkTheme,
              home: const Scaffold(body: SettingsScreen()),
            ),
          ),
        );
        await tester.pump();

        await tester.scrollUntilVisible(
          find.text('Candlelight'),
          250,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Candlelight'), findsOneWidget);
        expect(find.text('Deep Amber'), findsOneWidget);
        expect(find.text('Ember Red'), findsOneWidget);
        expect(find.text('Max Dim Floor'), findsOneWidget);

        await tester.scrollUntilVisible(
          find.text('Morning Check-In'),
          250,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Morning Check-In'), findsOneWidget);

        await tester.scrollUntilVisible(
          find.text('Soften Earlier Apps'),
          250,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Soften Earlier Apps'), findsOneWidget);

        await tester.scrollUntilVisible(
          find.text('Import Sleep Journal (JSON)'),
          250,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Import Sleep Journal (JSON)'), findsOneWidget);
      },
    );

    testWidgets('RhythmView renders 30-Day Calm Rhythm and Evening Habits', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final db = DoomLessDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final now = DateTime.now();
      await db.insertSleepLog(
        SleepLogsCompanion.insert(
          date: now,
          windDownDurationMinutes: 45,
          success: true,
          rating: const Value(5),
          factors: const Value('Reading, Herbal tea'),
        ),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            doomlessDatabaseProvider.overrideWithValue(db),
          ],
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            home: const Scaffold(body: RhythmView()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('30-DAY CALM RHYTHM'), findsOneWidget);
      expect(find.text('1 of 30'), findsOneWidget);
      expect(find.text('EVENING HABITS'), findsOneWidget);
      expect(find.text('Reading'), findsAtLeastNWidgets(1));
      expect(find.text('Reflect on last night'), findsOneWidget);
    });

    test('computeTopSleepInsight gently notes disrupting factors on a dip', () {
      final logs = [
        SleepLog(
          id: 1,
          date: DateTime(2026, 12, 1),
          windDownDurationMinutes: 45,
          success: true,
          rating: 2,
          factors: 'Late caffeine',
        ),
        SleepLog(
          id: 2,
          date: DateTime(2026, 12, 2),
          windDownDurationMinutes: 45,
          success: true,
          rating: 2,
          factors: 'Late caffeine',
        ),
        SleepLog(
          id: 3,
          date: DateTime(2026, 12, 3),
          windDownDurationMinutes: 45,
          success: true,
          rating: 5,
          factors: null,
        ),
      ];

      final insight = computeTopSleepInsight(logs);
      expect(insight, isNotNull);
      expect(insight!.factor, equals('Late caffeine'));
      expect(insight.summary, contains('worth noticing gently'));
    });

    test('deleteSleepLog removes only the targeted entry', () async {
      final db = DoomLessDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final id1 = await db.insertSleepLog(
        SleepLogsCompanion.insert(
          date: DateTime(2026, 12, 10),
          windDownDurationMinutes: 40,
          success: true,
        ),
      );
      final id2 = await db.insertSleepLog(
        SleepLogsCompanion.insert(
          date: DateTime(2026, 12, 11),
          windDownDurationMinutes: 50,
          success: true,
        ),
      );

      await db.deleteSleepLog(id1);
      final remaining = await db.getAllLogs();
      expect(remaining.length, equals(1));
      expect(remaining.first.id, equals(id2));
    });

    testWidgets(
      'MorningReflectionScreen renders balanced helpful and disrupting tags',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final db = DoomLessDatabase(NativeDatabase.memory());
        addTearDown(db.close);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              sharedPreferencesProvider.overrideWithValue(prefs),
              doomlessDatabaseProvider.overrideWithValue(db),
            ],
            child: MaterialApp(
              theme: AppTheme.darkTheme,
              home: const MorningReflectionScreen(),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 300));
        await tester.pump(const Duration(milliseconds: 300));

        expect(find.text('Read a book'), findsOneWidget);
        expect(find.text('Late caffeine'), findsOneWidget);
        expect(find.text('Screen in bed'), findsOneWidget);
      },
    );

    testWidgets('RhythmView swipe-to-delete removes log and supports Undo', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.625;
      addTearDown(tester.view.reset);

      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final db = DoomLessDatabase(NativeDatabase.memory());
      addTearDown(db.close);

      await db.insertSleepLog(
        SleepLogsCompanion.insert(
          date: DateTime.now(),
          windDownDurationMinutes: 45,
          success: true,
        ),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            doomlessDatabaseProvider.overrideWithValue(db),
          ],
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            home: const Scaffold(body: RhythmView()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.byType(Dismissible),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.drag(find.byType(Dismissible), const Offset(-500, 0));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.text('Undo'), findsOneWidget);
      expect((await db.getAllLogs()).length, equals(0));

      await tester.ensureVisible(find.text('Undo'));
      await tester.tap(find.text('Undo'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect((await db.getAllLogs()).length, equals(1));
    });

    test('OwlMood.fromProgress maps all sunset phases and snooze state', () {
      expect(OwlMood.fromProgress(0.0), equals(OwlMood.awake));
      expect(OwlMood.fromProgress(0.2), equals(OwlMood.yawning));
      expect(OwlMood.fromProgress(0.55), equals(OwlMood.midBlink));
      expect(OwlMood.fromProgress(0.9), equals(OwlMood.sleeping));
      expect(
        OwlMood.fromProgress(0.6, isSnoozed: true),
        equals(OwlMood.snoozed),
      );
      expect(
        OwlMood.fromProgress(0.4, isSkipped: true),
        equals(OwlMood.snoozed),
      );
    });
  });
}
