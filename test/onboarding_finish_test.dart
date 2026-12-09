import 'package:ekpssprep/app.dart';
import 'package:ekpssprep/core/services/ad_service.dart';
import 'package:ekpssprep/core/services/purchase_service.dart';
import 'package:ekpssprep/core/store/app_store.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Regression: the last onboarding page must always reach the app. Before the
/// fix its only action was an unguarded async chain (prefs write, then a push
/// to the paywall) with a busy flag that was never reset, so any failure there
/// left the Start button disabled forever and the app stuck on onboarding.
void main() {
  testWidgets('onboarding ends on home when the store has no plans',
      (tester) async {
    AdService.disabled = true;
    PurchaseService.disabled = true;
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
    for (var i = 0; i < 25; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }

    expect(find.text('Practice questions'), findsOneWidget);
    expect(find.text('Start'), findsNothing);
    expect(prefs.getBool('onboarded'), isTrue);
  });
}
