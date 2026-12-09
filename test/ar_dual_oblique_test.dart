import 'package:ekpssprep/core/l10n/strings.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('dual keeps nominative without a preposition', (tester) async {
    late BuildContext ctx;
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: const [Locale('ar'), Locale('en')],
        home: Builder(builder: (c) {
          ctx = c;
          return const SizedBox();
        }),
      ),
    );
    // studyDaysLeft ar: 'متبقٍ {n}' - no preposition/idafa head, so the
    // dual stays nominative يومان.
    final s = ctx.t('studyDaysLeft', {'n': '2'});
    expect(s.contains('يومان'), isTrue, reason: s);
    final a = ctx.t('answered', {'n': '2'});
    expect(a.contains('سؤالان مجاب عنهما'), isTrue, reason: a);
  });
}
