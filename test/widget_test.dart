import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:doomless/main.dart';

void main() {
  testWidgets('App boots up smoke test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    // We wrap it in a ProviderScope because DoomLess uses Riverpod.
    await tester.pumpWidget(const ProviderScope(child: DoomLessApp()));

    // Verify that the Sunset Demo Screen is displayed.
    expect(find.text('Sunset Engine Demo'), findsOneWidget);
    expect(find.byType(Slider), findsOneWidget);
  });
}
