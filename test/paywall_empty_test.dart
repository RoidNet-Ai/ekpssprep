// The empty state is a state a user really meets: the store answers with no
// offerings, or never answers. It must show a message and a retry that asks the
// store again, not a paywall with nothing to buy.
import 'package:ekpssprep/core/l10n/strings.dart';
import 'package:ekpssprep/core/services/purchase_service.dart';
import 'package:ekpssprep/features/paywall/paywall_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('no offerings shows a message and a retry that asks again',
      (tester) async {
    var calls = 0;
    PurchaseService.offeringsOverride = () async {
      calls++;
      return null; // the store has nothing to sell
    };
    addTearDown(() => PurchaseService.offeringsOverride = null);

    await tester.pumpWidget(const MaterialApp(home: PaywallPage()));
    await tester.pumpAndSettle();

    expect(find.text(enStrings['pwPlansUnavailable']!), findsOneWidget,
        reason: 'the user must be told the plans could not be loaded');
    expect(find.text(enStrings['pwRetry']!), findsOneWidget,
        reason: 'an empty store response must offer a retry');
    expect(calls, greaterThan(0));

    final before = calls;
    await tester.tap(find.text(enStrings['pwRetry']!));
    await tester.pumpAndSettle();

    expect(calls, greaterThan(before),
        reason: 'the retry must ask the store again, not just repaint');
  });
}
