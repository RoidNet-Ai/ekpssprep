import 'package:ekpssprep/app.dart';
import 'package:ekpssprep/core/services/ad_service.dart';
import 'package:ekpssprep/core/services/purchase_service.dart';
import 'package:ekpssprep/core/store/app_store.dart';
import 'package:ekpssprep/widgets/back_scope.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late int exits;
  setUp(() {
    exits = 0;
    BackScope.exit = () => exits++;
    AdService.disabled = true;
    PurchaseService.disabled = true;
  });

  Future<void> boot(WidgetTester t, Map<String, Object> prefs) async {
    SharedPreferences.setMockInitialValues({'langCode': 'en', ...prefs});
    final p = await SharedPreferences.getInstance();
    await t.pumpWidget(
      ProviderScope(
        overrides: [prefsProvider.overrideWithValue(p)],
        child: const RoidnetApp(),
      ),
    );
    for (var i = 0; i < 20; i++) {
      await t.pump(const Duration(milliseconds: 200));
    }
  }

  Future<void> back(WidgetTester t) async {
    await t.binding.handlePopRoute();
    for (var i = 0; i < 5; i++) {
      await t.pump(const Duration(milliseconds: 200));
    }
  }

  const snack = 'Press back again to exit';

  testWidgets(
    'home: other tab goes back to the first tab, then asks, then exits',
    (t) async {
      await boot(t, {'onboarded': true});
      await t.tap(find.text('Settings'));
      for (var i = 0; i < 5; i++) {
        await t.pump(const Duration(milliseconds: 200));
      }
      await back(t);
      expect(exits, 0);
      expect(find.text('Practice questions'), findsOneWidget);
      expect(find.text(snack), findsNothing);
      await back(t);
      expect(find.text(snack), findsOneWidget);
      expect(exits, 0);
      await back(t);
      expect(exits, 1);
      await t.pump(const Duration(seconds: 3));
    },
  );

  testWidgets('home: a slow second back only asks again', (t) async {
    await boot(t, {'onboarded': true});
    await back(t);
    await t.pump(const Duration(seconds: 3));
    await back(t);
    expect(exits, 0);
    await t.pump(const Duration(seconds: 3));
  });
}
