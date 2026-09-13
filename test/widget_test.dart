import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:doomless/main.dart';
import 'package:doomless/features/settings/data/preferences_repository.dart';

void main() {
  testWidgets('App boots up smoke test', (WidgetTester tester) async {
    // Set up mock SharedPreferences
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    // Build our app and trigger a frame.
    // We wrap it in a ProviderScope because DoomLess uses Riverpod.
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
        ],
        child: const DoomLessApp(),
      ),
    );

    // Verify that the Welcome Screen is displayed since onboarding is not complete.
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is RichText &&
            widget.text.toPlainText().contains('Welcome to DoomLess'),
      ),
      findsOneWidget,
    );
    expect(find.text('Get Started'), findsOneWidget);
  });
}
