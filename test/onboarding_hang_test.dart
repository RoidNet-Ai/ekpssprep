import 'dart:async';

import 'package:ekpssprep/app.dart';
import 'package:ekpssprep/core/services/ad_service.dart';
import 'package:ekpssprep/core/services/purchase_service.dart';
import 'package:ekpssprep/core/store/app_store.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The real device failure: Start, paywall, close, welcome offer, close, and
/// the app sat on the last onboarding page with the Start button disabled. The
/// finish handler was awaiting the paywall push; closing the paywall swaps it
/// for the welcome offer with pushReplacement, which orphans the route whose
/// future was being awaited, so the finally that goes home never ran.
///
/// The app must now reach home without waiting on the store at all. This test
/// makes the store call never return and still expects home.
void main() {
  testWidgets('onboarding reaches home when the store call never returns',
      (tester) async {
    AdService.disabled = true;
    PurchaseService.disabled = true;
    PurchaseService.offeringsOverride = () => Completer<Offerings?>().future;
    addTearDown(() => PurchaseService.offeringsOverride = null);
    SharedPreferences.setMockInitialValues({'langCode': 'en'});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [prefsProvider.overrideWithValue(prefs)],
        child: const RoidnetApp(),
      ),
    );
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    expect(find.text('Next'), findsOneWidget);

    for (var page = 0; page < 2; page++) {
      await tester.tap(find.text('Next'));
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 200));
      }
    }
    expect(find.text('Start'), findsOneWidget);

    await tester.tap(find.text('Start'));
    // Home must appear without waiting for the store.
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    expect(find.text('Practice questions'), findsOneWidget);
    // Then let the 5s store timeout fire so no timer outlives the test.
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }

    expect(find.text('Practice questions'), findsOneWidget);
    expect(find.text('Start'), findsNothing);
    expect(prefs.getBool('onboarded'), isTrue);
  });
}
