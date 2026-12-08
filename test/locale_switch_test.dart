import 'package:ekpssprep/app.dart';
import 'package:ekpssprep/core/l10n/strings.dart';
import 'package:ekpssprep/core/services/ad_service.dart';
import 'package:ekpssprep/core/services/purchase_service.dart';
import 'package:ekpssprep/core/store/app_store.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Regression test for the stale const-page bug: pages in the home shell and
/// const route builders must rebuild after a language switch.
void main() {
  testWidgets('locale switch rebuilds visible pages', (tester) async {
    AdService.disabled = true;
    PurchaseService.disabled = true;
    SharedPreferences.setMockInitialValues({'langCode': 'en', 'onboarded': true});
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
    expect(find.text(enStrings['practiceTitle']!), findsOneWidget);
    // Open Settings tab and switch language to Arabic.
    await tester.tap(find.text(enStrings['navSettings']!));
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 120));
    }
    await tester.tap(find.byType(DropdownButton<String>).first);
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 120));
    }
    await tester.tap(find.text(langNativeNames['ar']!).last);
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 120));
    }
    // Back to the first tab: content must be Arabic, not stale English.
    await tester.tap(find.text(arStrings['navPractice']!));
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 120));
    }
    expect(find.text(arStrings['practiceTitle']!), findsOneWidget);
    expect(find.text(enStrings['practiceTitle']!), findsNothing);
  });
}
