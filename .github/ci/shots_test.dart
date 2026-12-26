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


/// The screen a frame belongs to, as a name two frames can be compared by.
///
/// The route the frame was taken on, without its hash, plus the screen's own title.
/// Three questions on one mock-exam page are three images, three hashes and one
/// screen, so the question text cannot be the marker; the title can. Two tabs share
/// one route in this app's shell, so the route alone cannot be the marker either.
/// Both together name the screen and nothing else.
/// Record a screen the walk cannot photograph, with the reason it cannot.
///
/// The reason is a named one, from the guard's closed vocabulary: a gap that says
/// "no-arrival" and a gap that says "one-surface" send the next reader to different
/// places, and the guard refuses a reason nobody chose.
void _gap(String dirPath, String id, String why, {String reason = 'no-arrival'}) {
  debugPrint('GAP $id: $why; no frame is named $id');
  File('$dirPath/manifest.txt')
      .writeAsStringSync('- $id#0 not-applicable:$reason\n', mode: FileMode.append);
}

/// The label drawn under the navigation destination nearest [at], or null.
///
/// The bottom bar is the one place the app says what a screen is called. The walker taps
/// a destination, so it knows which one it means, and reading the text under the tap is
/// exact where guessing a title is not.
String? navLabelAt(WidgetTester t, Offset at) {
  final size = t.view.physicalSize / t.view.devicePixelRatio;
  String? best;
  var bestD = double.infinity;
  for (final e in find.byType(Text).evaluate()) {
    final w = e.widget as Text;
    final s = (w.data ?? w.textSpan?.toPlainText() ?? '').trim();
    if (s.isEmpty || s.length > 24) continue;
    final ro = e.renderObject;
    if (ro is! RenderBox || !ro.hasSize) continue;
    final c = ro.localToGlobal(ro.size.center(Offset.zero));
    if (c.dy < size.height * 0.85) continue;
    final d = (c - at).distance;
    if (d < bestD) {
      bestD = d;
      best = s;
    }
  }
  return best;
}

/// The screen a frame belongs to, as a name two frames can be compared by.
///
/// Two rules, one fallback. When the bottom bar is on screen the screen is the label of
/// the destination the walk tapped. When the shell is not on screen the frame is on a
/// pushed route, and the title at the top of the page is the name.
///
/// Both halves were learned the hard way: the first Text in the tree is the question on a
/// question page, and the topmost text is the app's own title on every tab.
String screenMarker(WidgetTester t, {Offset? at}) {
  final top = stackTop(t)?.top ?? '';
  final route = top.replaceFirst(RegExp(r'#[^#]*$'), '');
  if (at != null) {
    final label = navLabelAt(t, at);
    if (label != null && label.isNotEmpty) {
      return route.isEmpty ? 'tab:$label' : '$route :: tab:$label';
    }
  }
  final size = t.view.physicalSize / t.view.devicePixelRatio;
  final cutoff = size.height * 0.22;
  final looksNumeric = RegExp(r'^[0-9:.,/ %+-]+$');
  String title = '';
  var bestY = double.infinity;
  for (final e in find.byType(Text).evaluate().take(40)) {
    final w = e.widget as Text;
    final s = (w.data ?? w.textSpan?.toPlainText() ?? '').trim();
    if (s.length < 4 || looksNumeric.hasMatch(s)) continue;
    final ro = e.renderObject;
    if (ro is! RenderBox || !ro.hasSize) continue;
    final y = ro.localToGlobal(Offset.zero).dy;
    if (y > cutoff || y >= bestY) continue;
    bestY = y;
    title = s.length > 48 ? s.substring(0, 48) : s;
  }
  if (title.isEmpty) return route;
  return route.isEmpty ? title : '$route :: $title';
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

// Whether a route is stacked on top of the shell. This is the only arrival signal
// a scroll cannot fake. Two other signals were tried here and both were wrong in
// opposite directions on this app: "the screen changed" is satisfied by a scroll,
// and "the tapped row is gone" is satisfied when the scroll moves that row out of
// view - which is how pad kept a frame of the practice list under the name detail -
// while a real detail page that repeats the row's words as its title reads as no
// arrival at all. A detail page is a pushed route, so the navigator is asked.
// Where the navigation stack stands: how many routes are stacked, and which one is
// on top. Both, because neither alone is arrival. Depth alone misses a replace, which
// keeps the depth and swaps the screen. canPop alone is wrong at depth two: standing
// on a pushed screen, every push is canPop-true before and after the tap, so a correct
// tap read as no navigation and the screen behind it became unphotographable.
class StackTop {
  const StackTop(this.depth, this.top);
  final int depth;
  final String top;
  @override
  String toString() => 'depth $depth, top $top';
}

// The pages-based navigator's stack, or null when this navigator does not use the
// pages API. Null is not "no navigation": it means this walker cannot judge arrival
// here, and the caller records a named gap instead of guessing from a boolean that
// means something else.
// A stack top, from whichever navigator this app uses.
//
// The pages API is the clean read where it exists, but it is empty on a Navigator
// 1.0 app even while routes are pushed, and null here means "unmeasured", which the
// tap steps record as a gap. That is how one capture lost cta and detail with the
// taps having worked: the walker could not see the stack, so it blamed the app.
//
// When pages is empty the stack is read from the routes themselves. A route is on
// the stack while it is active, and the one on top is the current one, so counting
// the active routes is the depth and naming the current route is the top.
StackTop? stackTop(WidgetTester t) {
  final f = find.byType(Navigator);
  if (f.evaluate().isEmpty) return null;
  try {
    final pages = t.state<NavigatorState>(f.first).widget.pages;
    if (pages.isNotEmpty) {
      final last = pages.last;
      final name = last.name == null ? '' : ':${last.name}';
      final key = last.key == null ? '' : '#${last.key}';
      return StackTop(pages.length, '${last.runtimeType}$name$key');
    }
  } catch (_) {
    // A navigator that cannot be read here is not the end of it: the routes below
    // may still be visible.
  }
  try {
    final active = <Route<dynamic>>{};
    Route<dynamic>? current;
    for (final e in t.allElements) {
      // ModalRoute.of registers the element as a dependent of that route, and a
      // deactivated element is not a descendant of it any more: asking about one is
      // what made the canary throw a framework assertion during the next rebuild.
      if (!e.mounted) continue;
      Route<dynamic>? r;
      try {
        r = ModalRoute.of(e);
      } catch (_) {
        r = null;
      }
      if (r == null || !r.isActive) continue;
      active.add(r);
      if (r.isCurrent) current = r;
    }
    if (active.isEmpty || current == null) return null;
    // The route's own identity, not only its type and name: two pushes of the same
    // route type with no name are two different screens, and comparing type and name
    // alone reads the second one as no navigation at all - which is the defect this
    // fallback exists to fix, one level down.
    final name = current.settings.name == null ? '' : ':${current.settings.name}';
    return StackTop(active.length, '${current.runtimeType}$name#${current.hashCode}');
  } catch (_) {
    return null;
  }
}

// Which arrival fact fired, or null when neither did. Pure, so the test suite can
// hold the cases: a push at depth one, a push from depth two, a replace that keeps
// the depth, and a tap that changed nothing.
String? arrivalReason(StackTop? before, StackTop? after) {
  if (before == null || after == null) return null;
  if (after.depth > before.depth) return 'depth ${before.depth} -> ${after.depth}';
  if (after.top != before.top) return 'the top of the stack changed to ${after.top}';
  return null;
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
    // Which device kind this set was drawn on. The verifier matches a set to a
    // table row by this line, and without it the whole set is unmeasurable: a
    // complete capture that nothing can compare, which is what happened on the
    // first dispatch. The workflow declares the kind because it booted the
    // simulator and cannot be wrong about it, and there is deliberately no
    // default here - a run that forgot to say which device writes no line at
    // all, and the verifier keeps refusing that set rather than filing it under
    // a guess.
    const shotKind = String.fromEnvironment('SHOT_KIND');
    File('$dirPath/manifest.txt')
        .writeAsStringSync(shotKind.isEmpty ? '' : '# kind: $shotKind\n');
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

    Future<bool> shot(String label, {Offset? at, String? expect}) async {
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
        // Which screen this frame is, in the form two frames can be compared by: the
        // guard refuses two ids that record one marker, so this is the screen and not
        // the content that happens to be on it.
        // Where the step declared what it meant to photograph, the derived name has to
        // contain it and the set fails loudly, naming both, when it does not.
        final mk = screenMarker(t, at: at);
        if (expect != null && expect.isNotEmpty && !mk.contains(expect)) {
          throw StateError('the step declared it was photographing "$expect" and the frame '
              'named $label is on "$mk": the marker and the tap disagree, so the name the '
              'guard compares by would be wrong');
        }
        File('$dirPath/manifest.txt').writeAsStringSync(
            '$p $label#$n${mk.isEmpty ? '' : ' marker=$mk'}' + '\n',
            mode: FileMode.append);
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
    final usedMarkers = <String, String>{};
    Future<bool> shotScreen(String label, {Offset? at, String? expect}) async {
      if (!seen.add(pageSig(t))) {
        debugPrint('NOTE $label: same text signature as an earlier screen');
      }
      // A screen this walk already photographed, reached again under another id: the
      // app draws both ids on one surface. Record that instead of photographing it
      // twice - the guard refuses two ids on one marker, and a frame that has to be
      // dropped is better not written at all.
      final mk = screenMarker(t, at: at);
      final owner = usedMarkers[mk];
      if (mk.isNotEmpty && owner != null && owner != label) {
        _gap(dirPath, label, 'the app draws $label on the same screen as $owner',
            reason: 'one-surface');
        return true;
      }
      final ok = await shot(label, at: at, expect: expect);
      if (ok && mk.isNotEmpty) usedMarkers[mk] = label;
      return ok;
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
    final tabs0 = navTargets(t);
    await shotScreen('main',
        at: tabs0.isEmpty ? null : tabs0.first,
        expect: tabs0.isEmpty ? null : navLabelAt(t, tabs0.first));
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
      // The label under the destination the walk just tapped is the screen's own name,
      // and the frame has to agree with it.
      final tabLabel = navLabelAt(t, p);
      if (await shotScreen('tab${tabNo + 1}', at: p, expect: tabLabel)) tabNo++;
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
    // The scroll step stays as a check and stops shipping a frame. The scrolled state
    // is the screen main already is, and two frames of one screen is padding however
    // their hashes differ - the marker guard refuses it, and a set that has to drop
    // the frame anyway is better off not writing it.
    //
    // What the step is for is proving that content below the fold really renders, so
    // the assertion is on the scroll offset and not on the pixels: pixels differ for
    // any reason at all - a blinking cursor, an animation, a clock - and a drag that
    // moved nothing can still change them.
    if (extent < 0) {
      throw StateError('the capture could not read the scroll position on this device, so it '
          'cannot say whether this screen scrolls');
    }
    if (extent == 0) {
      debugPrint('SCROLL fits: no content below the fold on this device');
    } else if (n < 9) {
      await t.drag(sc.first, const Offset(0, -420));
      await pumpFor(t, 1500);
      var after = before;
      try {
        after = t.state<ScrollableState>(find.byType(Scrollable).first).position.pixels;
      } catch (_) {}
      final moved = after - before;
      debugPrint('SCROLL extent=$extent before=$before after=$after moved=$moved');
      if (moved < 24) {
        throw StateError('the scroll drag moved the scrollable by $moved px, which is noise: '
            'extent=$extent before=$before after=$after. This step exists to prove content '
            'below the fold renders, and this capture cannot say that');
      }
    }
    if (n < 9) {
      // A real list row first: midRow() takes whatever text sits in the middle of
      // the screen, which on this app can be a filter chip or a header, and a tap
      // there opens nothing.
      final row = firstUnlockedRow(t) ?? midRow(t);
      if (row != null) {
        debugPrint('STEP row');
        final before = stackTop(t);
        await t.tapAt(row);
        await pumpFor(t, 2500);
        // A step that taps must prove it arrived before it names a frame, and a
        // pushed route is the proof. The pixels cannot do it: the practice list
        // scrolled down is a genuinely different image and different text from the
        // top of the same list, so no hash rule and no text signature can tell it
        // from a screen the walker navigated to.
        final why = arrivalReason(before, stackTop(t));
        if (why == null) {
          debugPrint('GAP detail: the tap changed nothing on the navigation stack '
              '(before=$before, after=${stackTop(t)}); no frame is named detail');
          File('$dirPath/manifest.txt').writeAsStringSync(
              '- detail#0 not-applicable:no-arrival\n',
              mode: FileMode.append);
        } else {
          debugPrint('ARRIVED $why');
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
