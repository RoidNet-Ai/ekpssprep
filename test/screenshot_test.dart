// STATUS 24 Dec 2026: this capture test FAILS at head with its own gate.
// The failure is an expect() on a JSON map the test builds itself
// ('{"turkce":[10,8],"mat":[9,6],...}') rather than on the rendered frame.
// Diagnosed, not fixed.
@Tags(['screenshots'])
library;

import 'dart:io';
import 'dart:ui' as ui;

import 'package:ekpssprep/app.dart';
import 'package:ekpssprep/core/l10n/strings.dart';
import 'package:ekpssprep/core/services/ad_service.dart';
import 'package:ekpssprep/core/services/purchase_service.dart';
import 'package:ekpssprep/core/store/app_store.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:clock/clock.dart';

/// The instant every frame is drawn at: the day the set was shot. These screens
/// print dates and countdowns, so a capture taken on the wall clock asserts that
/// day - a countdown moves a day per day and the frame goes red with no commit
/// to blame. The harness pins the clock here; lib/ reads it through clock.now().
final DateTime kShotAt = DateTime.utc(2026, 12, 21, 9, 30);

/// A capture test with the clock frozen at [kShotAt] for the whole body, so
/// every date on every frame comes from the pin and not from the runner.
void shotTest(String description, Future<void> Function(WidgetTester tester) body,
    {dynamic skip, Timeout? timeout, List<String>? tags}) {
  testWidgets(description,
      (tester) => withClock(Clock.fixed(kShotAt), () => body(tester)),
      skip: skip, timeout: timeout, tags: tags);
}

/// Store screenshots. Run locally with:
///   flutter test --tags screenshots test/screenshot_test.dart
/// The captures land in test/captures/ and are committed on purpose: the
/// store-image workflow (.github/workflows/store_images_generate.yml) runs
/// this test, builds the frames, then commits test/captures back to the
/// branch it was dispatched on. Nothing ignores that directory.

Future<void> _loadFonts() async {
  final icons = await File('test/fonts/MaterialIcons-Regular.otf').readAsBytes();
  final loader = FontLoader('MaterialIcons')
    ..addFont(Future.value(ByteData.sublistView(icons)));
  await loader.load();
  final almarai = FontLoader('Almarai');
  for (final w in ['Light', 'Regular', 'Bold', 'ExtraBold']) {
    final f = File('assets/fonts/almarai/Almarai-$w.ttf').readAsBytes();
    almarai.addFont(f.then(ByteData.sublistView));
  }
  await almarai.load();
  final roboto = FontLoader('Roboto');
  for (final w in ['Regular', 'Medium', 'Bold']) {
    final f = File('test/fonts/Roboto-$w.ttf').readAsBytes();
    roboto.addFont(f.then(ByteData.sublistView));
  }
  await roboto.load();
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 120));
  }
}

void _go(WidgetTester tester, String path) {
  final ctx = tester.element(find.byType(RepaintBoundary).first);
  GoRouter.of(ctx).go(path);
}

/// The store as the seed left it, taken when `_pump` writes the seed and before
/// any frame is drawn. A snapshot taken inside the save is taken after the taps
/// that reached the screen, so a recorded answer would already be inside it and
/// the check would pass on a frame that showed the walk rather than the seed.
Map<String, String> _seedStore = const {};

Future<void> _save(WidgetTester tester, String name) async {
  // A frame is a function of the seed only if drawing it changes nothing in the
  // store. This app writes its progress from a free function rather than a
  // store, so the only way to see it is to read the whole key set against the
  // seed, including a key the walk added.
  final shotPrefs = await SharedPreferences.getInstance();
  final ro = tester.renderObject(find.byType(RepaintBoundary).first)
      as RenderRepaintBoundary;
  await tester.runAsync(() async {
    final img = await ro.toImage(pixelRatio: 3.0);
    final data = await img.toByteData(format: ui.ImageByteFormat.png);
    final f = File('test/captures/$name.png')..createSync(recursive: true);
    f.writeAsBytesSync(data!.buffer.asUint8List());
  });
  final now = <String, String>{
    for (final k in shotPrefs.getKeys()) k: shotPrefs.get(k).toString(),
  };
  for (final k in {..._seedStore.keys, ...now.keys}) {
    expect(
      now[k],
      _seedStore[k],
      reason: _seedStore.containsKey(k)
          ? 'drawing $name changed "$k": seeded ${_seedStore[k]}, stored '
              '${now[k]}. The frame shows the taps rather than the seed; run '
              'with --dart-define=CAPTURE_MODE=true.'
          : 'drawing $name wrote "$k", which the seed does not have: '
              '${now[k]}. A frame may not add to the store either.',
    );
  }
}

Future<void> _pump(WidgetTester tester,
    {required String lang, String theme = 'light', double scale = 1.0}) async {
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({
    'langCode': lang,
    'themeCode': theme,
    'textScale': scale,
    'ekStats': '{"turkce":[10,8],"mat":[9,6],"tarih":[12,10],"yurt":[6,5],"cog":[5,3]}',
    'ekMockBest': 22,
  });
  final prefs = await SharedPreferences.getInstance();
  _seedStore = {for (final k in prefs.getKeys()) k: prefs.get(k).toString()};
  await tester.pumpWidget(
    ProviderScope(
      overrides: [prefsProvider.overrideWithValue(prefs)],
      child: const RoidnetApp(),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 2600));
  await _settle(tester);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() {
    AdService.disabled = true;
    PurchaseService.disabled = true;
  });
  setUpAll(_loadFonts);
  setUpAll(_loadDeclaredFonts);
  setUpAll(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('dev.fluttercommunity.plus/package_info'),
      (call) async => <String, dynamic>{
        'appName': 'EKPSS',
        'packageName': 'com.roidnet.ekpssprep',
        'version': '1.0.0',
        'buildNumber': '1',
      },
    );
  });

  for (final l in supportedLangCodes) {
    shotTest('contrast $l', (tester) async {
      await _pump(tester, lang: l, theme: 'contrast', scale: 1.3);
      _go(tester, '/question/q8');
      await _settle(tester);
      await _save(tester, '${l}_contrast');
      // Only the capture job asks for the walk, and it asks twice: STORE_SHOTS
      // here and CAPTURE_MODE in the dart-define. A plain flutter test must not
      // go red for a walk it never asked for, and a job that loses the define
      // must not go green: it fails here, and one that loses both leaves an
      // empty set for the count guard.
    }, skip: Platform.environment['STORE_SHOTS'] != '1');
    shotTest('screens $l', (tester) async {
      await _pump(tester, lang: l);
      _go(tester, '/onboarding');
      await _settle(tester);
      await _save(tester, '${l}_onboarding');
      _go(tester, '/home');
      await _settle(tester);
      await _save(tester, '${l}_library');
      await tester.tap(find.text(allStrings[l]!['navMock']!));
      await _settle(tester);
      await _save(tester, '${l}_mock');
      await tester.tap(find.text(allStrings[l]!['navPractice']!));
      await _settle(tester);
      _go(tester, '/question/q0');
      await _settle(tester);
      await _save(tester, '${l}_question');
      await tester.tap(find.text('B').first);
      await _settle(tester);
      await _save(tester, '${l}_answered');
      _go(tester, '/home');
      await _settle(tester);
      await tester.tap(find.text(allStrings[l]!['navGlossary']!));
      await _settle(tester);
      await _save(tester, '${l}_glossary');
      await tester.tap(find.text(allStrings[l]!['examFacts']!));
      await _settle(tester);
      await _save(tester, '${l}_examfacts');
      await tester.tap(find.text(allStrings[l]!['examFacts']!));
      await _settle(tester);
      await tester.tap(find.text(allStrings[l]!['navStats']!));
      await _settle(tester);
      await _save(tester, '${l}_stats');
      // Settings
      await tester.tap(find.text(allStrings[l]!['navSettings']!));
      await _settle(tester);
      await tester.drag(find.byType(ListView).first, const Offset(0, -250));
      await _settle(tester);
      await _save(tester, '${l}_settings');
    }, skip: Platform.environment['STORE_SHOTS'] != '1');
  }
}

/// Register every family the app declares in pubspec.yaml.
///
/// The loader above lists families by hand, so a family the theme names but that
/// list never mentions renders as Ahem in a headless capture: a solid block where
/// the text should be, with nothing failing. This walks pubspec instead, so a
/// family added to the theme is registered the moment it is declared.
Future<void> _loadDeclaredFonts() async {
  final lines = File('pubspec.yaml').readAsLinesSync();
  String? family;
  for (final line in lines) {
    final fam = RegExp(r'^\s*-\s*family:\s*(\S+)').firstMatch(line);
    if (fam != null) {
      family = fam.group(1);
      continue;
    }
    final asset = RegExp(r'^\s*-\s*asset:\s*(\S+)').firstMatch(line);
    if (asset != null && family != null) {
      final loader = FontLoader(family);
      loader.addFont(
        Future.value(
          File(asset.group(1)!).readAsBytesSync().buffer.asByteData(),
        ),
      );
      await loader.load();
    }
  }
}
