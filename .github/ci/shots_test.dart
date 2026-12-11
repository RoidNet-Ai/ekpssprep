import 'dart:convert';
import 'dart:io';
import 'package:shared_preferences/shared_preferences.dart';
// The app builds its widgets from package:material_ui, a re-hosted copy of the
// material library with its own Scaffold, InkWell, NavigationBar and the rest. A
// walker importing flutter/material.dart gets classes the app never builds, so
// every byType below finds nothing and falls back to pixels: that is how the
// Arabic tab walk came to treat the leftmost target as home in every repo.
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:ekpssprep/main.dart' as app;

Future<void> pumpFor(WidgetTester t, int ms) async {
  for (var i = 0; i < ms ~/ 100; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

const _go = [
  'next', 'continue', 'start', 'get started', 'begin', 'done', "let's go", 'ok', 'got it', 'accept',
  'ileri', 'i\u0307leri', 'devam', 'ba\u015fla', 'basla', 'bitti', 'tamam', 'kabul',
  '\u0627\u0644\u062a\u0627\u0644\u064a', '\u0645\u062a\u0627\u0628\u0639\u0629', '\u0627\u0628\u062f\u0623', '\u062a\u0645', '\u0645\u0648\u0627\u0641\u0642',
];

String pageSig(WidgetTester t) {
  final parts = <String>[];
  for (final e in find.byType(Text).evaluate().take(40)) {
    final w = e.widget as Text;
    final s = (w.data ?? w.textSpan?.toPlainText() ?? '').trim();
    if (s.isNotEmpty) parts.add(s);
  }
  return parts.join('|');
}


// The shell's own tab bar, found by widget type: a card chevron sitting in the
// same bottom strip is never mistaken for a tab. Falls back to the pixel
// heuristic when an app builds its bar some other way.
// Destination order in the widget tree is the logical order: index 0 is home
// in every locale. This used to sort the centres by dx and call the leftmost
// tab home. In an RTL shell the leftmost destination is the LAST one, usually
// settings, so the reset tap and the home scroll photographed settings and
// called it home.
List<Offset> navTargets(WidgetTester t) {
  final res = <Offset>[];
  for (final bar in find.byType(NavigationBar).evaluate()) {
    for (final e in find.descendant(of: find.byElementPredicate((x) => x == bar), matching: find.byType(NavigationDestination)).evaluate()) {
      try { res.add(t.getCenter(find.byElementPredicate((x) => x == e))); } catch (_) {}
    }
  }
  // No geometry fallback: the element order is the app's own destination order,
  // which is logical order and is already correct in Arabic. A bar that cannot be
  // read here returns empty, and requireNavTargets() is what fails loudly.
  return res;
}

// The tab bar, or a loud stop. A finder that cannot resolve is a broken harness,
// not a screen without tabs, and it must never fall back to geometry: the pixel
// fallback is what let the leftmost target be read as home in Arabic, in every
// repo, for weeks.
List<Offset> requireNavTargets(WidgetTester t, String where) {
  final found = navTargets(t);
  if (found.length >= 2) return found;
  final texts = find
      .byType(Text)
      .evaluate()
      .map((e) => ((e.widget as Text).data ?? '').trim())
      .where((s) => s.isNotEmpty)
      .take(10)
      .join(' | ');
  throw StateError('$where: the tab bar did not resolve - ${found.length} targets '
      'from ${find.byType(NavigationBar).evaluate().length} NavigationBar widgets; '
      'texts on screen: $texts');
}



Offset? goButton(WidgetTester t) {
  Offset? best;
  for (final e in find.byType(Text).evaluate()) {
    final w = e.widget as Text;
    final s = (w.data ?? w.textSpan?.toPlainText() ?? '').trim().toLowerCase();
    if (s.isEmpty) continue;
    if (!(_go.contains(s) || _go.any((k) => k.length > 3 && s.startsWith(k)) || s.startsWith('start ') || s.startsWith('ba\u015fla') || s.startsWith('\u0627\u0628\u062f\u0623'))) continue;
    try {
      final c = t.getCenter(find.byElementPredicate((x) => x == e));
      if (best == null || c.dy > best.dy) best = c;
    } catch (_) {}
  }
  if (best != null) return best;
  final size = t.view.physicalSize / t.view.devicePixelRatio;
  for (final e in find.byType(Text).evaluate()) {
    final w = e.widget as Text;
    final s = (w.data ?? '').trim().toLowerCase();
    if (s.isEmpty || s == 'back' || s == 'skip' || s == 'geri' || s.startsWith('skip')) continue;
    try {
      final c = t.getCenter(find.byElementPredicate((x) => x == e));
      if (c.dy > size.height * 0.85 && c.dy < size.height - 4 && (best == null || c.dx > best.dx)) best = c;
    } catch (_) {}
  }
  return best;
}

Offset? closeIcon(WidgetTester t) {
  final size = t.view.physicalSize / t.view.devicePixelRatio;
  Offset? best;
  for (final e in find.byType(Icon).evaluate()) {
    final w = e.widget as Icon;
    if (w.icon != Icons.close && w.icon != Icons.cancel) continue;
    try {
      final c = t.getCenter(find.byElementPredicate((x) => x == e));
      if (c.dy < size.height * 0.25 && (best == null || c.dy < best.dy)) best = c;
    } catch (_) {}
  }
  return best;
}

Offset? midRow(WidgetTester t) {
  final size = t.view.physicalSize / t.view.devicePixelRatio;
  Offset? best;
  var bestD = 1e9;
  for (final e in find.byType(Text).evaluate()) {
    final w = e.widget as Text;
    final s = (w.data ?? '').trim();
    if (s.length < 4) continue;
    try {
      final c = t.getCenter(find.byElementPredicate((x) => x == e));
      if (c.dy < size.height * 0.22 || c.dy > size.height * 0.85) continue;
      final d = (c.dy - size.height * 0.5).abs();
      if (d < bestD) { bestD = d; best = c; }
    } catch (_) {}
  }
  return best;
}

// The middle row's label as well as its position, because the label is what the
// arrival check below has to look for afterwards. A tap that opens a detail page
// takes that row off the screen. A tap that only scrolled the list leaves the row
// where it was, and the frame that follows is the list wearing a detail's name -
// which is how this app produced six rows for five surfaces on pad, with the
// practice list photographed twice under two ids and no detail screen at all.
({Offset at, String text})? midRowWithText(WidgetTester t) {
  final size = t.view.physicalSize / t.view.devicePixelRatio;
  ({Offset at, String text})? best;
  var bestD = 1e9;
  for (final e in find.byType(Text).evaluate()) {
    final w = e.widget as Text;
    final s = (w.data ?? '').trim();
    if (s.length < 4) continue;
    try {
      final c = t.getCenter(find.byElementPredicate((x) => x == e));
      if (c.dy < size.height * 0.22 || c.dy > size.height * 0.85) continue;
      final d = (c.dy - size.height * 0.5).abs();
      if (d < bestD) { bestD = d; best = (at: c, text: s); }
    } catch (_) {}
  }
  return best;
}

// A row of the app's own list, in the app's own words. Used for the tiles whose
// label is the only stable thing about them across languages.
Offset? labelTap(WidgetTester t, List<String> labels) {
  final size = t.view.physicalSize / t.view.devicePixelRatio;
  for (final e in find.byType(Text).evaluate()) {
    final w = e.widget as Text;
    final s = (w.data ?? w.textSpan?.toPlainText() ?? '').trim().toLowerCase();
    if (s.isEmpty || !labels.any((k) => s == k)) continue;
    try {
      final c = t.getCenter(find.byElementPredicate((x) => x == e));
      if (c.dy < size.height * 0.1 || c.dy > size.height * 0.9) continue;
      return c;
    } catch (_) {}
  }
  return null;
}

// The first list row that is not locked. The practice list mixes free questions
// with rows carrying a lock, and tapping a locked one opens the unlock offer
// instead of a question, so the walker skips those rows.
Offset? firstUnlockedRow(WidgetTester t) {
  final size = t.view.physicalSize / t.view.devicePixelRatio;
  Offset? best;
  for (final e in find.byType(ListTile).evaluate()) {
    final locked = find
        .descendant(
          of: find.byElementPredicate((x) => x == e),
          matching: find.byIcon(Icons.lock_outline),
        )
        .evaluate()
        .isNotEmpty;
    if (locked) continue;
    try {
      final c = t.getCenter(find.byElementPredicate((x) => x == e));
      if (c.dy < size.height * 0.22 || c.dy > size.height * 0.92) continue;
      if (best == null || c.dy < best.dy) best = c;
    } catch (_) {}
  }
  return best;
}

void main() {
  final b = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('store shots', (t) async {
    const dirPath = String.fromEnvironment('SHOT_DIR', defaultValue: '/tmp/shots/x');
    // The language comes from the app's own setting, not the simulator locale,
    // so an Arabic pass really renders the Arabic UI.
    const shotLang = String.fromEnvironment('SHOT_LANG', defaultValue: 'en');
    Directory(dirPath).createSync(recursive: true);
    // flutter_test checks that the test left ErrorWidget.builder alone, and the
    // app sets it in main(). Save it here and put it back when the test ends.
    final savedErrorBuilder = ErrorWidget.builder;
    addTearDown(() => ErrorWidget.builder = savedErrorBuilder);
    // A retried run writes into the same directory; start from an empty manifest
    // so no screen id is recorded twice.
    File('$dirPath/manifest.txt').writeAsStringSync('');
    var n = 0;
    // Frames already captured in this pass, by their bytes. Two shots that
    // produce the same image are the same screen however the widget tree got
    // there, so the second is dropped instead of being written under a new id.
    final capturedBytes = <List<int>>[];
    var shotCalls = 0;
    bool sameAsEarlier(List<int> bytes) {
      for (final prev in capturedBytes) {
        if (prev.length != bytes.length) continue;
        var same = true;
        for (var i = 0; i < bytes.length; i++) {
          if (prev[i] != bytes[i]) { same = false; break; }
        }
        if (same) return true;
      }
      return false;
    }

    Future<bool> shot(String label) async {
      // A screenshot taken too early can return the previous surface, so an
      // image that repeats an earlier frame is retried before it is dropped.
      for (var attempt = 0; attempt < 3; attempt++) {
        await b.convertFlutterSurfaceToImage();
        await t.pump();
        final bytes = await b.takeScreenshot('s${shotCalls++}');
        if (sameAsEarlier(bytes)) {
          debugPrint('SKIP $label: identical to an earlier frame (try ${attempt + 1})');
          await pumpFor(t, 800);
          continue;
        }
        capturedBytes.add(bytes);
        final p = '$dirPath/${(++n).toString().padLeft(2, '0')}.png';
        File(p).writeAsBytesSync(bytes);
        // The guard reads this: which screen each file is.
        File('$dirPath/manifest.txt').writeAsStringSync('$p $label#$n' + '\n', mode: FileMode.append);
        debugPrint('SHOT $n $label');
        return true;
      }
      return false;
    }

    // Screens already photographed. A screen captured under one id is never
    // photographed again under another, so a tap that lands in a nested flow
    // cannot fill the set with the same screen under different names.
    // The screen's text signature is a hint, not the decision: a screen whose
    // texts repeat is still photographed, and the image comparison above drops
    // it only when the pixels really are the same. Deciding on the text alone
    // skipped real screens and missed repeats at the same time.
    final seen = <String>{};
    Future<bool> shotScreen(String label) async {
      if (!seen.add(pageSig(t))) {
        debugPrint('NOTE $label: same text signature as an earlier screen');
      }
      return shot(label);
    }
    // Stage prints: a pass that hangs before the first screen must say where it
    // stopped, otherwise a hang and a slow start look the same from the log.
    // Written to the artifact as well as the log: a process killed by the
    // alarm loses whatever the test reporter had buffered, and a hang that
    // leaves no trace is the thing we are trying to end.
    void trace(String m) {
      debugPrint(m);
      try {
        File('$dirPath/trace.txt').writeAsStringSync('$m\n', mode: FileMode.append);
      } catch (_) {}
    }
    trace('BOOT start lang=$shotLang');
    final sp = await SharedPreferences.getInstance();
    trace('BOOT prefs ready');
    await sp.setString('langCode', shotLang);
    // Fixture: a plausible used device, for screenshots only. Never runs in a real install.
    await sp.setString('ekStats', jsonEncode({
      'turkce': [172, 141],
      'mat': [178, 143],
      'tarih': [148, 122],
      'cog': [122, 100],
      'yurt': [133, 108],
    }));
    await sp.setInt('ekMockBest', 24);
    trace('BOOT launching app');
    await app.main();
    trace('BOOT app.main returned');
    await pumpFor(t, 7000);
    trace('BOOT first pump done');

    for (var k = 0; k < 3; k++) {
      final c = closeIcon(t);
      if (c == null) break;
      debugPrint('STEP close');
      await t.tapAt(c);
      await pumpFor(t, 2000);
    }

    var steps = 0;
    while (steps < 12 && navTargets(t).length < 2) {
      final p = goButton(t);
      if (p == null) break;
      debugPrint('STEP go $steps');
      await t.tapAt(p);
      await pumpFor(t, 2500);
      steps++;
    }
    await shotScreen('main');
    final tabs = requireNavTargets(t, 'tabs');
    // The tab loop is only meaningful on the home screen. If onboarding never
    // finished, fail here instead of photographing the same screen four times.
    if (tabs.length < 2) {
      throw StateError('home screen not reached: ${tabs.length} tabs after onboarding');
    }
    debugPrint('STEP tabs ${tabs.length} lang=$shotLang');
    final home = tabs.first;
    var tabNo = 0;
    for (final p in tabs) {
      if (n >= 9) break;
      // Back to the home tab before every tab shot: a tap that lands in a nested
      // flow would otherwise leave the next tab shot photographing that flow.
      await t.tapAt(home);
      await pumpFor(t, 1500);
      await t.tapAt(p);
      await pumpFor(t, 2500);
      if (navTargets(t).length < 2) {
        // That tap opened a nested flow instead of switching tabs. Back out so
        // the next shot is not taken inside it.
        debugPrint('BACK tab${tabNo + 1}: left the shell');
        await t.binding.handlePopRoute();
        await pumpFor(t, 1500);
        continue;
      }
      if (await shotScreen('tab${tabNo + 1}')) tabNo++;
    }
    await t.tapAt(home);
    await pumpFor(t, 2000);
    final sc = find.byType(Scrollable);
    var extent = 0.0;
    var before = 0.0;
    if (sc.evaluate().isNotEmpty) {
      try {
        final st = t.state<ScrollableState>(sc.first);
        extent = st.position.maxScrollExtent;
        before = st.position.pixels;
      } catch (_) {
        extent = -1;
      }
    }
    debugPrint('SCROLL extent=$extent before=$before');
    if (extent == 0) {
      // The content genuinely fits on this device. That is the only honest
      // reason to have no scroll screen, and it is recorded rather than left
      // to look like a walker that stopped walking.
      debugPrint('NA scroll: no scroll extent on this device');
      File('$dirPath/manifest.txt')
          .writeAsStringSync('- scroll#0 not-applicable:no-scroll-extent\n', mode: FileMode.append);
    } else if (extent < 0) {
      throw StateError('the capture could not read the scroll position on this device, so it '
          'cannot say whether this screen scrolls');
    } else if (n < 9) {
      await t.drag(sc.first, const Offset(0, -420));
      await pumpFor(t, 1500);
      var after = before;
      try {
        after = t.state<ScrollableState>(find.byType(Scrollable).first).position.pixels;
      } catch (_) {}
      debugPrint('SCROLL extent=$extent before=$before after=$after');
      if (after == before) {
        throw StateError('the scroll drag did not move the scrollable: extent=$extent '
            'before=$before after=$after; the walker never scrolled, so this is a walker '
            'defect and not a screen this device cannot produce');
      }
      if (!await shotScreen('scroll')) {
        throw StateError('the scrollable moved from $before to $after but the frame is '
            'identical to one already taken; a pinned header or a stuck scrollable');
      }
    }
    if (n < 9) {
      final row = midRowWithText(t);
      if (row != null) {
        debugPrint('STEP row');
        final sigBefore = pageSig(t);
        final navBefore = navTargets(t).length;
        await t.tapAt(row.at);
        await pumpFor(t, 2500);
        // A step that taps must prove it arrived before it names a frame. The
        // pixels cannot do this: a scrolled list is a genuinely different image
        // and different text from the top of the same list, so no hash rule and
        // no text signature can tell it from a screen the walker navigated to.
        // Only the navigation can say whether the navigation happened.
        // The check errs towards a gap, never towards a frame: a detail page that
        // repeats the tapped row's own words as its title reads as "did not
        // arrive", and the set loses an optional frame rather than gaining one
        // with a false name.
        final sigAfter = pageSig(t);
        final leftShell = navBefore > 0 && navTargets(t).isEmpty;
        final rowStillThere = sigAfter.contains(row.text);
        final arrived = leftShell || (!rowStillThere && sigAfter != sigBefore);
        if (!arrived) {
          debugPrint('GAP detail: the tap left the shell=$leftShell and the tapped '
              'row is still on screen=$rowStillThere; no frame is named detail');
          manifestLines.add('- detail#0 not-applicable:no-arrival');
          File('$dirPath/manifest.txt')
              .writeAsStringSync('${manifestLines.join('\n')}\n');
        } else {
          await shotScreen('detail');
        }
      }
    }

    // A practice question answered, and the study plan. Both are screens the tab
    // loop never enters, and the answered one is the only place the app shows its
    // explanation.
    if (n < 9) {
      for (var i = 0; i < 3 && navTargets(t).length < 2; i++) {
        await t.binding.handlePopRoute();
        await pumpFor(t, 1200);
      }
      final nav = navTargets(t);
      if (nav.length >= 2) {
        await t.tapAt(nav[1]);
        await pumpFor(t, 2500);
        final study = labelTap(t, const [
          'study plan',
          '\u00e7al\u0131\u015fma plan\u0131',
          '\u062e\u0637\u0629 \u0627\u0644\u062f\u0631\u0627\u0633\u0629',
        ]);
        if (study == null) {
          debugPrint('NOTE study: no study-plan tile on the practice list');
        } else {
          debugPrint('STEP study');
          await t.tapAt(study);
          await pumpFor(t, 2500);
          await shotScreen('study');
          await t.binding.handlePopRoute();
          await pumpFor(t, 1500);
        }
        final q = firstUnlockedRow(t);
        if (q == null) {
          debugPrint('NOTE answer: no unlocked question row to open');
        } else {
          debugPrint('STEP answer');
          await t.tapAt(q);
          await pumpFor(t, 3000);
          final opt = firstUnlockedRow(t);
          if (opt == null) {
            debugPrint('NOTE answer: the question page showed no option row');
          } else {
            await t.tapAt(opt);
            await pumpFor(t, 2000);
            await shotScreen('answer');
          }
        }
      } else {
        debugPrint('NOTE answer: the shell bar was not on screen to reach Practice');
      }
    }
    // The walk is done. If the process then fails to exit, this line is the last
    // thing in the trace and it tells us the hang is in teardown, after the last
    // screen, and not in the walk itself.
    trace('TEST body end shots=$n');

    // Leave the app on its shell, then prove the frames are on disk and exit. The
    // walk ending on a pushed route leaves flutter_test waiting for the app, and on
    // some apps that wait never returns: two passes finished their walk and the job
    // still died at its limit. Every frame is written by then, so the capture ends
    // here, and only after the manifest and the files agree.
    for (var i = 0; i < 4 && navTargets(t).length < 2; i++) {
      await t.binding.handlePopRoute();
      await pumpFor(t, 800);
    }
    final rows = File('$dirPath/manifest.txt')
        .readAsLinesSync()
        .where((l) => l.trim().isNotEmpty && !l.startsWith('-'))
        .toList();
    final missing = rows
        .map((l) => l.split(' ').first)
        .where((p) => !File(p).existsSync() || File(p).lengthSync() == 0)
        .toList();
    if (missing.isNotEmpty || rows.length != n) {
      throw StateError('the capture took $n frames but ${rows.length} manifest rows '
          'name ${missing.length} missing or empty files: ${missing.join(", ")}');
    }
    debugPrint('FLUSH ok frames=$n');
    // No exit here. `exit(0)` inside the body ends the process before the test
    // reporter sees the test finish, and the runner then prints "No tests were
    // found. 0 tests passed" and fails the job even though every frame is on
    // disk. Run 48537418126 finished its body and reported one passing test six
    // seconds later, so the body is allowed to end on its own; the job's alarm
    // still bounds a walk that never returns.
  });
}
