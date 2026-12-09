// Arabic count strings must agree with the number: one, two, 3-10 and 11+
// each take a different form, so a hard-coded singular reads wrong from three
// upwards.
import 'package:ekpssprep/core/l10n/strings.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('free limit row and free banner agree with the count', (
    tester,
  ) async {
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
    final few = ctx.t('freeLimitRow', {'free': '3', 'total': '8', 'left': '5'});
    expect(few.contains('3 أسئلة مجانية'), isTrue, reason: few);
    expect(few.contains('8 أسئلة'), isTrue, reason: few);
    expect(few.contains('5 أسئلة مقفلة'), isTrue, reason: few);
    final one = ctx.t('freeLimitRow', {'free': '1', 'total': '8', 'left': '7'});
    expect(one.contains('سؤال واحد مجاني'), isTrue, reason: one);
    expect(one.contains('7 أسئلة مقفلة'), isTrue, reason: one);
    final many = ctx.t('freeLimitRow', {'free': '11', 'total': '20', 'left': '9'});
    expect(many.contains('11 سؤالًا مجانيًا'), isTrue, reason: many);
    final bannerFew = ctx.t('freeBanner', {'n': '4'});
    expect(bannerFew.contains('4 أسئلة مفتوحة'), isTrue, reason: bannerFew);
    final bannerOne = ctx.t('freeBanner', {'n': '1'});
    expect(bannerOne.contains('سؤال واحد مفتوح'), isTrue, reason: bannerOne);
  });
}
