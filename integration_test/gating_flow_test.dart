import 'package:ekpssprep/main.dart' as app;
// The app builds its widgets from package:material_ui, which is a different
// widget set from flutter/material: its FilledButton, CircleAvatar, ListTile and
// NavigationBar are separate classes. A finder built on flutter/material's
// types finds none of them, which is what "Found 0 widgets with type
// FilledButton" meant while the Next button was on screen.
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'device_wait.dart';
import 'package:integration_test/integration_test.dart';

/// Free-tier gating on a real device/emulator, fresh install, no purchase:
/// every module card states its free split (35% per module, capped at 100),
/// the first question of each module opens and is answerable, the module
/// list shows the boundary row and lock icons from the first paid question,
/// answering the last free Turkish question and tapping Next lands on the
/// locked screen (no answer options), a locked item offers the rewarded
/// video (+10 in the module today) or Pro, the mock exam tab is Pro-locked,
/// and the paywall compare card states the free allowance. This is the
/// regression net for the QuestionPage leak fixed in PR #9: Next/deep-link
/// must never walk a free user through the paid bank.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  // Real delay + one pump: a pump-loop settle is minutes-slow on a real
  // device with ads rendering, which is what timed these tests out.
  Future<void> settle(WidgetTester t, [int ms = 2500]) async {
    await Future<void>.delayed(Duration(milliseconds: ms));
    await t.pump();
  }

  // The top route's ListView is last in the tree; routes underneath stay
  // mounted, so .first would drag a covered list. Vertical only: the module
  // chips row is a horizontal Scrollable inside the same ListView, and .last
  // sometimes picked it, so the drags moved a 515px strip and left the question
  // list where it was - which is why the boundary-row step passed in one run and
  // failed in the next.
  Finder listScrollable() => find
      .byWidgetPredicate(
          (w) => w is Scrollable && w.axisDirection == AxisDirection.down)
      .last;

  // Jump the position in steps smaller than the viewport, never drag.
  //
  // Two things went wrong with drags. scrollUntilVisible/ensureVisible
  // pumpAndSettle, which never settles while ads and progress animations run,
  // so they hang for minutes per call. And a 650px drag is a fling: it travels
  // far past the row a step is looking for, so the row is never on screen at
  // the moment the loop looks. Run 50009390116 ended with the Turkish list at
  // rows 242-247 and the boundary row at 86 never seen, having scrolled past
  // it. A jump of 60% of the viewport cannot skip a row, and a jump cannot be
  // swallowed by a gesture, an overscroll or a fling.
  //
  // Both directions are searched, because the list can be left anywhere: the
  // practice list keeps its offset when the module changes.
  Future<void> scrollTo(WidgetTester t, Finder f, {bool up = false}) async {
    if (f.hitTestable().evaluate().isNotEmpty) return;
    final p = t.state<ScrollableState>(listScrollable()).position;
    final step = p.viewportDimension * 0.6;
    debugPrint('scrollTo: from ${p.pixels.toStringAsFixed(0)} of '
        '${p.maxScrollExtent.toStringAsFixed(0)}, step ${step.toStringAsFixed(0)}');
    for (final dir in [1.0, -1.0]) {
      var guard = 0;
      while (guard++ < 200) {
        if (f.hitTestable().evaluate().isNotEmpty) return;
        final next = (p.pixels + dir * step)
            .clamp(p.minScrollExtent, p.maxScrollExtent)
            .toDouble();
        if (next == p.pixels) break;
        p.jumpTo(next);
        await settle(t, 200);
      }
    }
    debugPrint('scrollTo: MISSED at ${p.pixels.toStringAsFixed(0)} of '
        '${p.maxScrollExtent.toStringAsFixed(0)}');
    expect(f, findsWidgets,
        reason: 'scroll target never became visible: $f');
  }

  Future<void> tapFinder(WidgetTester t, Finder f) async {
    if (f.hitTestable().evaluate().isEmpty) await scrollTo(t, f);
    await t.tap(f.hitTestable().first);
    await settle(t);
  }

  // Opens a module from the overview and proves it opened. A tap on the module
  // name can land on a chip or a label and leave the overview up, and the walk
  // then fails much later with a message about a row that was never on screen.
  Future<void> openModule(WidgetTester t, String name, int free) async {
    final banner = find.text('Free version: first $free questions unlocked');
    for (var attempt = 0; attempt < 3; attempt++) {
      if (banner.evaluate().isNotEmpty) return;
      await scrollTo(t, find.text(name));
      await tapFinder(t, find.text(name).first);
      await settle(t, 1200);
    }
    expect(banner, findsWidgets,
        reason: 'tapping $name must open its module list');
  }

  // The first few texts on screen, so a log line can say where the list is.
  String onScreen() => find
      .byType(Text)
      .evaluate()
      .map((e) => (e.widget as Text).data)
      .whereType<String>()
      .take(8)
      .join(' | ');

  // The practice list keeps its scroll offset when the module changes, so a
  // module can open already scrolled past the row a step is looking for, and
  // scrollTo only drags one way. Dragging was unreliable here (twelve 3000px
  // drags still left the Turkish list at row 240), so jump the position
  // instead: it cannot be swallowed by a gesture or an overscroll.
  Future<void> toTop(WidgetTester t) async {
    final position = t.state<ScrollableState>(listScrollable()).position;
    debugPrint('toTop: was ${position.pixels} of ${position.maxScrollExtent}');
    position.jumpTo(position.minScrollExtent);
    await settle(t, 300);
    debugPrint('toTop: now ${position.pixels}');
    // Say so if it did not stick, rather than letting a later step fail with
    // "row not found" while the list is somewhere else entirely.
    expect(position.pixels, 0, reason: 'toTop must leave the list at the top');
  }

  // module name -> (free, total, locked) at 35% per module capped at 100.
  const modules = <String, (int, int, int)>{
    'Turkish': (86, 247, 161),
    'Mathematics': (95, 272, 177),
    'History of the Republic': (74, 212, 138),
    'Citizenship': (71, 202, 131),
    'Geography of Turkey': (62, 178, 116),
  };

  testWidgets('free tier: splits, first questions, boundary, locks, mock',
      timeout: const Timeout(Duration(minutes: 12)),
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

    // Fresh install: walk onboarding if it is showing.
    if (find.text('Study at your pace').evaluate().isNotEmpty) {
      await tester.tap(find.byType(FilledButton));
      await settle(tester);
      await tester.tap(find.byType(FilledButton));
      await settle(tester);
      await tester.tap(find.byType(FilledButton));
      await settle(tester, 6000);
    }
    // A first-open paywall is pushed on top of home once the store's offerings
    // load; close it without buying.
    await closeFirstOpenPaywall(tester, home: find.text('Practice questions'));
    debugPrint('GATING STAGE: home');
    expect(find.text('Practice questions'), findsOneWidget,
        reason: 'home/practice tab should be visible, no purchase made');

    // (1) Module cards state the free split; first question of each module
    // opens and is answerable.
    for (final entry in modules.entries) {
      final (free, total, locked) = entry.value;
      final split = '$free of $total questions are free, $locked locked.';
      await scrollTo(tester, find.text(split));
      expect(find.text(split), findsOneWidget,
          reason: '${entry.key} card must state its free split');

      await scrollTo(tester, find.text(entry.key));
      await tapFinder(tester, find.text(entry.key).first);
      await toTop(tester);
      await until(tester, find.text('Free version: first $free questions unlocked'));
      expect(find.text('Free version: first $free questions unlocked'),
          findsOneWidget,
          reason: '${entry.key} list must state the free count');

      final firstTile = find.ancestor(
        of: find.descendant(
            of: find.byType(CircleAvatar), matching: find.text('1')),
        matching: find.byType(ListTile),
      );
      await tapFinder(tester, firstTile.first);
      // Answer options A-D are present and tappable. The question page loads
      // its bank through a platform channel, so wait for the options.
      final choiceA = find.descendant(
          of: find.byType(CircleAvatar), matching: find.text('A'));
      await until(tester, choiceA);
      expect(choiceA, findsOneWidget,
          reason: 'first ${entry.key} question must show answer options');
      await tapFinder(tester, choiceA);
      expect(find.textContaining('Why:'), findsOneWidget,
          reason: 'answering must reveal the explanation');
      await tester.pageBack();
      await settle(tester);

      // Back to the module overview.
      await tapFinder(tester, find.text('All').first);
    }

    debugPrint('GATING STAGE: // (2) Turkish list');
    // (2) Turkish list: boundary row + lock icons from question 87 onward.
    await openModule(tester, 'Turkish', 86);
    debugPrint('TURKISH OPEN: ${onScreen()}');
    await toTop(tester);
    debugPrint('AFTER toTop: ${onScreen()}');
    debugPrint('boundary row: onstage '
        '${find.text('Free questions end here').evaluate().length}, in tree '
        '${find.text('Free questions end here', skipOffstage: false).evaluate().length}');
    await scrollTo(tester, find.text('Free questions end here'));
    expect(find.text('86 of 247 questions are free, 161 locked.'),
        findsOneWidget,
        reason: 'boundary row must state the Turkish split');
    expect(find.text('Watch ad to unlock'), findsWidgets,
        reason: 'boundary row must offer the rewarded video');
    expect(find.text('See Pro plans'), findsWidgets,
        reason: 'boundary row must offer Pro');

    // (4) Tapping a locked item offers rewarded (+10 today) or Pro.
    final lockedTile = find.ancestor(
        of: find.byIcon(Icons.lock_outline), matching: find.byType(ListTile));
    await scrollTo(tester, lockedTile);
    await tapFinder(tester, lockedTile);
    expect(find.text('This question is locked'), findsOneWidget,
        reason: 'locked item tap must open the unlock dialog');
    expect(
        find.textContaining('unlock 10 more questions in this module'),
        findsOneWidget,
        reason: 'dialog must state the rewarded +10 offer');
    expect(find.text('Watch ad to unlock'), findsWidgets);
    expect(find.text('See Pro plans'), findsWidgets);
    await tapFinder(tester, find.text('Not now'));

    debugPrint('GATING STAGE: // (3) Last free');
    // (3) Last free Turkish question (#86): answer, Next -> locked screen
    // with no answer options (the PR #9 leak).
    final tile86 = find.ancestor(
      of: find.descendant(
          of: find.byType(CircleAvatar), matching: find.text('86')),
      matching: find.byType(ListTile),
    );
    await scrollTo(tester, tile86, up: true);
    await tapFinder(tester, tile86.first);
    final choiceA = find.descendant(
        of: find.byType(CircleAvatar), matching: find.text('A'));
    expect(choiceA, findsOneWidget,
        reason: 'question 86 is the last free one and must open');
    await tapFinder(tester, choiceA);
    await scrollTo(tester, find.text('Next'));
    await tapFinder(tester, find.text('Next'));
    await until(tester, find.text('This question is locked'));
    expect(find.text('This question is locked'), findsOneWidget,
        reason: 'Next after the last free question must hit the lock');
    expect(
        find.descendant(
            of: find.byType(CircleAvatar), matching: find.text('A')),
        findsNothing,
        reason: 'locked screen must not show answer options');
    expect(find.textContaining('Why:'), findsNothing);
    expect(find.text('Watch ad to unlock'), findsOneWidget);
    expect(find.text('See Pro plans'), findsOneWidget);

    debugPrint('GATING STAGE: // (5) Paywall');
    // (5) Paywall compare card states the free allowance.
    await tapFinder(tester, find.text('See Pro plans'));
    // The paywall loads its offerings over the network; wait for it to be up
    // rather than for a fixed four seconds.
    await until(tester, find.byIcon(Icons.close));
    // The compare card builds one string per row - "Free: 35% of each subject,
    // up to 100 \u00b7 Pro: All" - so an exact find.text never matches it. Run
    // 50012435893 failed here with the card on screen and the text in it.
    final freeAllowance = find.textContaining('35% of each subject, up to 100');
    await scrollTo(tester, freeAllowance);
    expect(freeAllowance, findsWidgets,
        reason: 'paywall compare must state the free allowance');
    // Close paywall (welcome offer may replace it once).
    for (var i = 0; i < 2; i++) {
      final close = find.byIcon(Icons.close);
      if (close.evaluate().isEmpty) break;
      await tester.tap(close.first);
      await settle(tester, 3000);
    }

    // Back from the locked screen to the list, then the mock tab is locked.
    if (find.text('Not now').evaluate().isNotEmpty) {
      await tapFinder(tester, find.text('Not now'));
    }
    // The paywall was opened from the locked question screen, so closing it
    // leaves that screen up: run 50015109363 failed here looking for the bottom
    // bar while the walk was still on "Question 547 of 1111". Come back to the
    // list first, and say so if the bar never appears.
    for (var i = 0; i < 3 && find.byType(NavigationBar).evaluate().isEmpty; i++) {
      final back = find.byType(BackButton);
      if (back.evaluate().isEmpty) break;
      await tester.tap(back.first);
      await settle(tester);
    }
    expect(find.byType(NavigationBar), findsOneWidget,
        reason: 'the walk must be back on the practice list before the mock tab');
    final mockTab = find.descendant(
        of: find.byType(NavigationBar), matching: find.text('Mock exam'));
    expect(mockTab, findsOneWidget);
    await tester.tap(mockTab);
    await settle(tester);
    expect(find.text('Mock exams are part of Pro.'), findsOneWidget,
        reason: 'mock exam tab must be Pro-locked for a free user');
  }));
}
