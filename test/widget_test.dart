import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:doomless/main.dart';
import 'package:doomless/core/theme/app_theme.dart';
import 'package:doomless/core/database/doomless_database.dart';
import 'package:doomless/features/settings/data/preferences_repository.dart';
import 'package:doomless/features/onboarding/presentation/bedtime_picker_screen.dart';
import 'package:doomless/features/onboarding/presentation/permissions_screen.dart';
import 'package:doomless/features/settings/presentation/settings_screen.dart';
import 'package:doomless/features/home/presentation/dashboard_screen.dart';
import 'package:doomless/features/home/presentation/views/rhythm_view.dart';
import 'package:doomless/features/morning_reflection/presentation/morning_reflection_screen.dart';
import 'package:drift/native.dart';

Future<ProviderScope> _wrapWithPrefs(
  Widget child, {
  Map<String, Object> initialPrefs = const {},
  DoomLessDatabase? db,
}) async {
  SharedPreferences.setMockInitialValues(initialPrefs);
  final prefs = await SharedPreferences.getInstance();
  final testDb = db ?? DoomLessDatabase(NativeDatabase.memory());

  return ProviderScope(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      doomlessDatabaseProvider.overrideWithValue(testDb),
    ],
    child: MaterialApp(
      theme: AppTheme.darkTheme,
      home: Scaffold(body: child),
    ),
  );
}

void main() {
  testWidgets('App boots to WelcomeScreen before onboarding', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final testDb = DoomLessDatabase(NativeDatabase.memory());
    addTearDown(testDb.close);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          doomlessDatabaseProvider.overrideWithValue(testDb),
        ],
        child: const DoomLessApp(),
      ),
    );

    expect(
      find.byWidgetPredicate(
        (w) =>
            w is RichText &&
            w.text.toPlainText().contains('Welcome to DoomLess'),
      ),
      findsOneWidget,
    );
    expect(find.textContaining('45 minutes'), findsOneWidget);
    expect(find.text('Get Started'), findsOneWidget);
  });

  testWidgets('BedtimePickerScreen reflects configured duration', (
    tester,
  ) async {
    final testDb = DoomLessDatabase(NativeDatabase.memory());
    addTearDown(testDb.close);
    final wrapped = await _wrapWithPrefs(
      const BedtimePickerScreen(),
      initialPrefs: {'sunsetDurationMinutes': 60},
      db: testDb,
    );
    await tester.pumpWidget(wrapped);
    expect(find.textContaining('60 minutes'), findsOneWidget);
  });

  testWidgets('PermissionsScreen displays transparent privacy message', (
    tester,
  ) async {
    final testDb = DoomLessDatabase(NativeDatabase.memory());
    addTearDown(testDb.close);
    final wrapped = await _wrapWithPrefs(const PermissionsScreen(), db: testDb);
    await tester.pumpWidget(wrapped);
    expect(find.text('Enable Permission'), findsOneWidget);
    expect(find.textContaining('never reads screen content'), findsOneWidget);
    expect(find.text('DAYLIGHT'), findsOneWidget);
    expect(find.text('SUNSET'), findsOneWidget);
  });

  testWidgets('SettingsScreen shows 15m-120m chips and Clear All Data', (
    tester,
  ) async {
    final testDb = DoomLessDatabase(NativeDatabase.memory());
    addTearDown(testDb.close);
    final wrapped = await _wrapWithPrefs(const SettingsScreen(), db: testDb);
    await tester.pumpWidget(wrapped);
    await tester.pump();

    expect(find.text('15m'), findsOneWidget);
    expect(find.text('45m'), findsOneWidget);
    expect(find.text('120m'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Clear All Local Data'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Clear All Local Data'), findsOneWidget);
  });

  testWidgets('MorningReflectionScreen does not fabricate 45m with no logs', (
    tester,
  ) async {
    final testDb = DoomLessDatabase(NativeDatabase.memory());
    addTearDown(testDb.close);
    final wrapped = await _wrapWithPrefs(
      const MorningReflectionScreen(),
      db: testDb,
    );
    await tester.pumpWidget(wrapped);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Good Morning'), findsOneWidget);
    expect(find.textContaining('45 minutes'), findsNothing);
    expect(find.textContaining('A fresh morning'), findsOneWidget);
  });

  testWidgets('RhythmView renders empty state and deduplicates same-day logs', (
    tester,
  ) async {
    final testDb = DoomLessDatabase(NativeDatabase.memory());
    addTearDown(testDb.close);
    final now = DateTime.now();
    await testDb.insertSleepLog(
      SleepLogsCompanion.insert(
        date: now,
        windDownDurationMinutes: 40,
        success: true,
      ),
    );
    await testDb.insertSleepLog(
      SleepLogsCompanion.insert(
        date: now,
        windDownDurationMinutes: 35,
        success: true,
      ),
    );

    final wrapped = await _wrapWithPrefs(const RhythmView(), db: testDb);
    await tester.pumpWidget(wrapped);
    await tester.pumpAndSettle();

    // Two rows on the same calendar day count as 1 night, not 2.
    expect(find.text('1 night'), findsOneWidget);
    expect(find.text('WIND-DOWN AVG'), findsOneWidget);
    expect(find.text('40m'), findsAtLeastNWidgets(1));
  });

  testWidgets('DashboardScreen renders FloatingDock without paint errors', (
    tester,
  ) async {
    final testDb = DoomLessDatabase(NativeDatabase.memory());
    addTearDown(testDb.close);
    final wrapped = await _wrapWithPrefs(
      const DashboardScreen(),
      initialPrefs: {
        'onboardingComplete': true,
        'bedtimeHour': 23,
        'bedtimeMinute': 0,
      },
      db: testDb,
    );
    await tester.pumpWidget(wrapped);
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Tonight'), findsOneWidget);
    expect(find.byKey(const ValueKey('dock_tab_1')), findsOneWidget);
    expect(find.byKey(const ValueKey('dock_tab_2')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('dock_tab_2')));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Settings'), findsOneWidget);
    expect(find.text('Preferences'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
