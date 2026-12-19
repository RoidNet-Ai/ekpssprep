import 'package:ekpssprep/main.dart' as app;
// The app builds its widgets from package:material_ui, whose FilledButton is a
// different class from flutter/material's, so a finder on the latter finds
// nothing even while the button is on screen.
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'device_wait.dart';
import 'package:integration_test/integration_test.dart';

/// Runs the real app on a real Android device/emulator. This is the only
/// faithful check of the onboarding flow: it boots `main()`, taps the real
/// buttons and asserts the pager actually moves.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  // Real delay + one pump: a pump-loop settle is minutes-slow on a real
  // device with ads rendering, which is what timed these tests out.
  Future<void> settle(WidgetTester t, [int ms = 2500]) async {
    await Future<void>.delayed(Duration(milliseconds: ms));
    await t.pump();
  }

  testWidgets('onboarding: Next moves the pager, Start reaches home',
      (tester) => walk(() async {
    // walk() puts FlutterError.onError and PlatformDispatcher.onError back
    // however this body ends: FirebaseService.init() replaces both, and the
    // binding asserts they are restored before it reports a failure.
    app.main();
    // The splash draws first and its boot work finishes after the frame that
    // built it, and the tree is empty until that first frame, so wait for a
    // real screen rather than for the splash to be gone.
    final booted = await untilAny(tester, [
      find.text('Study at your pace'),
      find.text('Practice questions'),
      find.byIcon(Icons.close),
    ], timeout: const Duration(seconds: 60));
    if (booted < 0) fail('the app never left the splash screen');

    // Page 1
    expect(find.text('Study at your pace'), findsOneWidget,
        reason: 'onboarding page 1 should be visible after splash');

    await tester.tap(find.byType(FilledButton));
    await settle(tester);
    expect(find.text('Every question explained (in Turkish)'), findsOneWidget,
        reason: 'tapping Next on page 1 must show page 2');

    await tester.tap(find.byType(FilledButton));
    await settle(tester);
    expect(find.text('Mock exams'), findsOneWidget,
        reason: 'tapping Next on page 2 must show page 3');

    await tester.tap(find.byType(FilledButton));
    // Onboarding completion writes the preference through a platform channel,
    // and a first-open paywall may be pushed on top of home once the store's
    // offerings load, so wait for home with a paywall in the way being an
    // ordinary outcome rather than a failure.
    await closeFirstOpenPaywall(tester, home: find.text('Practice questions'));
    expect(find.text('Practice questions'), findsOneWidget,
        reason: 'tapping Start must reach the home screen');
  }));
}
