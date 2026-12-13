import 'dart:ui' as ui;

import 'package:ekpssprep/main.dart' as app;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

/// App Review screen recording driver (Guideline 2.1), run on an iOS
/// simulator while `simctl io recordVideo` captures the screen. Drives the
/// real app with human-like pacing: onboarding -> home/subjects with free
/// counts -> free question + explanation -> mock exam (Pro locked) ->
/// paywall -> settings. No assertions beyond flow sanity; the video is
/// frame-checked afterwards.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  // Pause while pumping so animations/scrolls render smoothly on video.
  Future<void> pause(WidgetTester t, int ms) async {
    var left = ms;
    while (left > 0) {
      final step = left > 100 ? 100 : left;
      await Future<void>.delayed(Duration(milliseconds: step));
      await t.pump();
      left -= step;
    }
  }

  Future<void> tapAndPause(WidgetTester t, Finder f, int ms) async {
    // A native UMP/ATT pre-prompt ("Our app wants to stay free for you",
    // Continue button centred ~55% down) can modal-block Flutter taps;
    // it is a platform view, invisible to finders. Dismiss by coordinates
    // and retry once.
    for (var i = 0; i < 8 && f.hitTestable().evaluate().isEmpty; i++) {
      final size = t.view.physicalSize / t.view.devicePixelRatio;
      await t.tapAt(Offset(size.width / 2, size.height * 0.61));
      await pause(t, 2500);
    }
    await t.tap(f.hitTestable().first);
    await pause(t, ms);
  }

  Finder listScrollable() => find
      .descendant(
          of: find.byType(ListView), matching: find.byType(Scrollable))
      .last;

  Future<void> slowScroll(WidgetTester t, double dy) async {
    await t.timedDrag(
        listScrollable(), Offset(0, dy), const Duration(milliseconds: 900));
    await pause(t, 1600);
  }

  testWidgets('review recording flow',
      timeout: const Timeout(Duration(minutes: 6)), (tester) async {
    final origFlutterError = FlutterError.onError;
    final origPlatformError = ui.PlatformDispatcher.instance.onError;
    app.main();
    // iOS debug cold start + Firebase/RC init can sit on the splash for
    // well over 7 s (run 49133719079 failed before onboarding rendered).
    for (var i = 0; i < 60; i++) {
      await pause(tester, 1000);
      if (find.text('Study at your pace').evaluate().isNotEmpty ||
          find.text('Practice questions').evaluate().isNotEmpty) {
        break;
      }
    }

    // Onboarding: read each page, tap Next, then Start.
    if (find.text('Study at your pace').evaluate().isNotEmpty) {
      await pause(tester, 2600);
      await tapAndPause(tester, find.text('Next'), 3200);
      await tapAndPause(tester, find.text('Next'), 3200);
      await tapAndPause(tester, find.text('Start'), 6500);
    }
    // A first-open paywall may be pushed once offerings load; close it.
    for (var i = 0; i < 2; i++) {
      final close = find.byIcon(Icons.close);
      if (close.evaluate().isEmpty) break;
      await pause(tester, 2200);
      await tapAndPause(tester, close, 3000);
    }
    expect(find.text('Practice questions'), findsOneWidget);

    // Browse subjects and their free counts.
    await pause(tester, 2400);
    await slowScroll(tester, -620);
    await slowScroll(tester, -620);
    await pause(tester, 1400);
    await slowScroll(tester, 1240);

    // Open the Turkish subject and its first free question.
    await tapAndPause(tester, find.text('Turkish'), 4200);
    await slowScroll(tester, -620);
    await slowScroll(tester, 620);
    final firstTile = find.ancestor(
      of: find.descendant(
          of: find.byType(CircleAvatar), matching: find.text('1')),
      matching: find.byType(ListTile),
    );
    await tapAndPause(tester, firstTile, 4200);

    // Answer and read the explanation.
    await pause(tester, 2600);
    final choiceA = find.descendant(
        of: find.byType(CircleAvatar), matching: find.text('A'));
    await tapAndPause(tester, choiceA, 4600);
    expect(find.textContaining('Why:'), findsOneWidget);
    await slowScroll(tester, -560);
    await pause(tester, 1800);
    await tester.pageBack();
    await pause(tester, 2800);
    await tester.pageBack();
    await pause(tester, 3200);

    // Mock exam tab is Pro-locked; open the paywall from it.
    final mockTab = find.descendant(
        of: find.byType(NavigationBar), matching: find.text('Mock exam'));
    await tapAndPause(tester, mockTab, 4200);
    expect(find.text('Mock exams are part of Pro.'), findsOneWidget);
    await pause(tester, 1600);
    await tapAndPause(tester, find.byType(FilledButton), 6500);
    await slowScroll(tester, -620);
    await slowScroll(tester, -620);
    await pause(tester, 1600);

    // Close the paywall and finish in Settings.
    final close = find.byIcon(Icons.close);
    if (close.evaluate().isNotEmpty) {
      await tapAndPause(tester, close, 3000);
    } else {
      await tester.pageBack();
      await pause(tester, 3000);
    }
    final settingsTab = find.descendant(
        of: find.byType(NavigationBar), matching: find.text('Settings'));
    await tapAndPause(tester, settingsTab, 4200);
    await slowScroll(tester, -560);
    await pause(tester, 2400);

    FlutterError.onError = origFlutterError;
    ui.PlatformDispatcher.instance.onError = origPlatformError;
  });
}
