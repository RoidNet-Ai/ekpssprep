import 'package:ekpssprep/app.dart';
import 'package:ekpssprep/core/services/ad_service.dart';
import 'package:ekpssprep/core/services/purchase_service.dart';
import 'package:ekpssprep/core/store/app_store.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('app boots to practice questions', (tester) async {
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
    expect(find.text('Practice questions'), findsOneWidget);
    expect(find.text('Settings'), findsOneWidget);
  });
}
