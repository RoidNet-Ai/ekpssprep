/// Waiting helpers for device walks.
///
/// Two traps, each one a device run to learn the hard way:
/// - [pumpAndSettle] returns when no frame is pending, not when the action
///   finished, so an expectation after a tap that writes through a platform
///   channel races the navigation. Wait for the screen with [until].
/// - A finder that must resolve to exactly one element cannot express "wait
///   until anything matches": it throws instead of staying empty, and `.first`
///   throws on nothing rather than returning empty. Scroll with
///   [scrollUntilFound], which takes a plain finder.
library;

import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Waits for the screen a tap was supposed to reach, then returns.
///
/// Fails with the finder in the message, so the failure names the screen that
/// never arrived instead of the assertion that happened to run next.
Future<void> until(
  WidgetTester tester,
  Finder finder, {
  Duration timeout = const Duration(seconds: 20),
  Duration step = const Duration(milliseconds: 200),
}) async {
  final deadline = tester.binding.clock.now().add(timeout);
  while (tester.binding.clock.now().isBefore(deadline)) {
    await tester.pump(step);
    if (finder.evaluate().isNotEmpty) return;
  }
  fail('never appeared within ${timeout.inSeconds}s: $finder');
}

/// Scrolls a list until [finder] matches something, then returns.
///
/// Takes a plain finder, so several rows carrying the same line and no row yet
/// in view are both ordinary cases.
Future<void> scrollUntilFound(
  WidgetTester tester,
  Finder finder, {
  required Offset step,
  int maxScrolls = 40,
  Duration settle = const Duration(milliseconds: 350),
}) async {
  for (var i = 0; i < maxScrolls; i++) {
    if (finder.evaluate().isNotEmpty) return;
    await tester.drag(find.byType(Scrollable).first, step);
    await tester.pump(settle);
    await tester.pumpAndSettle();
  }
  fail('never scrolled into view: $finder');
}

/// Index of the first finder that matches within [timeout], or -1.
///
/// The tree is empty until the app draws its first frame, so "the splash is
/// gone" is true before anything has been built. Waiting for a real screen
/// avoids reading an empty tree as a finished boot.
Future<int> untilAny(
  WidgetTester tester,
  List<Finder> finders, {
  Duration timeout = const Duration(seconds: 30),
  Duration step = const Duration(milliseconds: 200),
}) async {
  final deadline = tester.binding.clock.now().add(timeout);
  while (tester.binding.clock.now().isBefore(deadline)) {
    for (var i = 0; i < finders.length; i++) {
      if (finders[i].evaluate().isNotEmpty) return i;
    }
    await tester.pump(step);
  }
  return -1;
}

/// Runs a walk and puts the app's error plumbing back however it ends.
///
/// `FirebaseService.init()` replaces `FlutterError.onError` and
/// `PlatformDispatcher.onError`. The test binding asserts that a test restored
/// both before it reports a failure, so a body that throws with the app's
/// handlers still installed dies on that assert instead of on its own
/// exception: the log reads "A test overrode FlutterError.onError" and names
/// nothing that happened. Restoring in a `finally` keeps the assert quiet.
///
/// The failure path also prints the last screen. A finder failure says "zero
/// widgets" and leaves the next reader guessing which screen was up.
Future<void> walk(Future<void> Function() body) async {
  final origFlutterError = FlutterError.onError;
  final origPlatformError = ui.PlatformDispatcher.instance.onError;
  // main() replaces this one too, and the binding asserts it is unchanged
  // when the test ends: "The value of ErrorWidget.builder was changed by the
  // test" is the same class of masking as the FlutterError.onError assert.
  final origErrorWidgetBuilder = ErrorWidget.builder;
  try {
    await body();
  } catch (error, stack) {
    debugPrint('WALK FAILED: $error');
    try {
      debugPrint('WALK ON SCREEN: ${_screenText(find.byType(Text))}');
      debugPrint(
          'WALK IN TREE: ${_screenText(find.byType(Text, skipOffstage: false))}');
    } catch (dumpError) {
      debugPrint('WALK DUMP FAILED: $dumpError');
    }
    debugPrint('WALK STACK: ${stack.toString().split('\n').take(8).join('\n')}');
    rethrow;
  } finally {
    FlutterError.onError = origFlutterError;
    ui.PlatformDispatcher.instance.onError = origPlatformError;
    ErrorWidget.builder = origErrorWidgetBuilder;
  }
}

/// The distinct non-empty strings of the [Text] widgets [finder] matches.
String _screenText(Finder finder) {
  final seen = <String>{};
  for (final element in finder.evaluate()) {
    final data = (element.widget as Text).data;
    if (data != null && data.trim().isNotEmpty) seen.add(data.trim());
  }
  return seen.take(60).join(' | ');
}

/// Closes a first-open paywall until [home] is the top screen.
///
/// `onboarding_page.dart` pushes `/paywall` on top of `/home` once the store's
/// offerings load, which can land seconds after Start, and a route on top makes
/// home's text offstage. Waiting on home alone reads a paywall that is doing
/// its job as "the app never reached home", so this waits for either screen and
/// closes whatever is up.
Future<void> closeFirstOpenPaywall(
  WidgetTester tester, {
  required Finder home,
  int rounds = 4,
  Duration wait = const Duration(seconds: 15),
}) async {
  final closeIcon = find.byIcon(Icons.close);
  for (var round = 0; round <= rounds; round++) {
    final found = await _firstMatching(tester, [home, closeIcon], wait);
    if (found == 0) return;
    if (found < 0 || round == rounds) break;
    await tester.tap(closeIcon.first);
    await _pause(tester, const Duration(seconds: 3));
  }
  fail('home never came to the top within ${wait.inSeconds}s a round: $home');
}

/// Index of the first finder that matches within [timeout], or -1.
Future<int> _firstMatching(
  WidgetTester tester,
  List<Finder> finders,
  Duration timeout,
) async {
  final deadline = tester.binding.clock.now().add(timeout);
  while (true) {
    for (var i = 0; i < finders.length; i++) {
      if (finders[i].evaluate().isNotEmpty) return i;
    }
    if (!tester.binding.clock.now().isBefore(deadline)) return -1;
    await _pause(tester, const Duration(milliseconds: 500));
  }
}

Future<void> _pause(WidgetTester tester, Duration duration) async {
  await Future<void>.delayed(duration);
  await tester.pump();
}
