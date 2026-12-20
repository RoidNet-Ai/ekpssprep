import 'package:ekpssprep/core/config/iap_config.dart';
import 'package:ekpssprep/core/store/app_store.dart';
import 'package:ekpssprep/core/services/ad_service.dart';
import 'package:ekpssprep/core/services/purchase_service.dart';
import 'package:ekpssprep/data/questions.dart';
import 'package:ekpssprep/features/practice/question_page.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Regression: the question page itself must gate paid questions. Before the
// fix only the list locked them, so answering a free question and tapping
// Next walked a free user through the whole paid bank.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final turkce = questions.where((q) => q.mod == 'turkce').toList();
  final freeCount = IAPConfig.freeCountFor(turkce.length);
  final lastFree = turkce[freeCount - 1];
  final firstLocked = turkce[freeCount];

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    AdService.disabled = true;
    // No Pro entitlement and billing never configured: gating stays on.
    PurchaseService.state.value = const ProState();
  });

  Future<void> pumpQuestion(WidgetTester tester, String id) async {
    // The page records through ProgressStore, which reads the app's one
    // SharedPreferences instance, so the page now needs the scope the app
    // gives it.
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [prefsProvider.overrideWithValue(prefs)],
        child: MaterialApp(
          locale: const Locale('en'),
          home: QuestionPage(questionId: id),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('a paid question opened directly stays locked', (tester) async {
    await pumpQuestion(tester, firstLocked.id);
    expect(find.text('This question is locked'), findsOneWidget);
    expect(find.textContaining('10 more questions'), findsOneWidget);
    expect(find.text('Watch ad to unlock'), findsOneWidget);
    // No answer options leak.
    expect(find.text('A'), findsNothing);
  });

  testWidgets('a free question opens without billing', (tester) async {
    await pumpQuestion(tester, turkce.first.id);
    expect(find.text('This question is locked'), findsNothing);
    expect(find.text('A'), findsOneWidget);
  });

  testWidgets('Next after the last free question hits the locked boundary',
      (tester) async {
    await pumpQuestion(tester, lastFree.id);
    await tester.tap(find.text('A'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Next'), 300);
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('This question is locked'), findsOneWidget);
    expect(find.text('A'), findsNothing);
  });
}
