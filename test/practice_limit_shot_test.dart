// LIMIT_SHOT=1 flutter test test/practice_limit_shot_test.dart
// -> build/limit/practice.png
// Renders the free-limit boundary row in the question list so the layout can
// be checked by eye. Skipped in the default test run.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:ekpssprep/core/services/purchase_service.dart';
import 'package:ekpssprep/core/store/app_store.dart';
import 'package:ekpssprep/core/theme/app_theme.dart';
import 'package:ekpssprep/features/practice/practice_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'practice limit row shot',
    skip: Platform.environment['LIMIT_SHOT'] == null,
    (tester) async {
      final sdk = Platform.environment['FLUTTER_ROOT']!;
      Future<ByteData> f(String p) async =>
          File(p).readAsBytesSync().buffer.asByteData();
      final rob = FontLoader('Roboto')
        ..addFont(f('$sdk/bin/cache/artifacts/material_fonts/Roboto-Regular.ttf'))
        ..addFont(f('$sdk/bin/cache/artifacts/material_fonts/Roboto-Bold.ttf'));
      await rob.load();
      final alm = FontLoader('Almarai')
        ..addFont(f('assets/fonts/almarai/Almarai-Regular.ttf'))
        ..addFont(f('assets/fonts/almarai/Almarai-Bold.ttf'));
      await alm.load();
      final icons = FontLoader('MaterialIcons')
        ..addFont(f(
            '$sdk/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf'));
      await icons.load();

      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);

      // Free tier active: the store looks configured and nothing is bought.
      PurchaseService.disabled = false;
      PurchaseService.debugConfigured = true;
      addTearDown(() => PurchaseService.debugConfigured = false);
      SharedPreferences.setMockInitialValues({'langCode': 'en'});
      final prefs = await SharedPreferences.getInstance();
      final key = GlobalKey();
      await tester.pumpWidget(
        RepaintBoundary(
          key: key,
          child: ProviderScope(
            overrides: [prefsProvider.overrideWithValue(prefs)],
            child: MaterialApp(
              debugShowCheckedModeBanner: false,
              locale: const Locale('en'),
              theme: AppTheme.build(Brightness.light),
              home: const Scaffold(body: PracticePage()),
            ),
          ),
        ),
      );
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 300));
      }

      // Overview first: the subject cards with their free counts.
      await tester.runAsync(() async {
        final b0 =
            key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final i0 = await b0.toImage(pixelRatio: 2);
        final d0 = await i0.toByteData(format: ui.ImageByteFormat.png);
        File('build/limit/overview.png')
          ..createSync(recursive: true)
          ..writeAsBytesSync(d0!.buffer.asUint8List());
      });

      // Open one module so the question list is shown.
      await tester.tap(find.text('Turkish'));
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 300));
      }

      // Scroll down to the free/locked boundary.
      for (var i = 0;
          i < 60 && find.text('Free questions end here').evaluate().isEmpty;
          i++) {
        await tester.drag(find.byType(ListView).first, const Offset(0, -700));
        await tester.pump(const Duration(milliseconds: 150));
      }
      for (var i = 0; i < 4; i++) {
        await tester.pump(const Duration(milliseconds: 300));
      }
      expect(find.text('Free questions end here'), findsOneWidget);

      await tester.runAsync(() async {
        final b =
            key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final img = await b.toImage(pixelRatio: 2);
        final data = await img.toByteData(format: ui.ImageByteFormat.png);
        File('build/limit/practice.png')
          ..createSync(recursive: true)
          ..writeAsBytesSync(data!.buffer.asUint8List());
      });
    },
  );
}
