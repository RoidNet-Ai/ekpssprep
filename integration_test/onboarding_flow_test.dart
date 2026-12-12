import 'dart:ui' as ui;

import 'package:ekpssprep/main.dart' as app;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

/// Runs the real app on a real Android device/emulator. This is the only
/// faithful check of the onboarding flow: it boots `main()`, taps the real
/// buttons and asserts the pager actually moves.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  Future<void> settle(WidgetTester t, [int ms = 4000]) async {
    final end = DateTime.now().add(Duration(milliseconds: ms));
    while (DateTime.now().isBefore(end)) {
      await t.pump(const Duration(milliseconds: 100));
    }
  }

  testWidgets('onboarding: Next moves the pager, Start reaches home',
      (tester) async {
    // FirebaseService.init() replaces FlutterError.onError and
    // PlatformDispatcher.onError, which the test binding asserts against
    // at the end of the test. Save and restore the originals.
    final origFlutterError = FlutterError.onError;
    final origPlatformError = ui.PlatformDispatcher.instance.onError;
    addTearDown(() {
      FlutterError.onError = origFlutterError;
      ui.PlatformDispatcher.instance.onError = origPlatformError;
    });
    app.main();
    await settle(tester, 8000);

    // Page 1
    expect(find.text('Study at your pace'), findsOneWidget,
        reason: 'onboarding page 1 should be visible after splash');

    await tester.tap(find.byType(FilledButton));
    await settle(tester);
    expect(find.text('Every question explained'), findsOneWidget,
        reason: 'tapping Next on page 1 must show page 2');

    await tester.tap(find.byType(FilledButton));
    await settle(tester);
    expect(find.text('Mock exams'), findsOneWidget,
        reason: 'tapping Next on page 2 must show page 3');

    await tester.tap(find.byType(FilledButton));
    await settle(tester, 6000);
    expect(find.text('Practice questions'), findsOneWidget,
        reason: 'tapping Start must reach the home screen');
  });
}
