import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:ekpssprep/core/config/iap_config.dart';
import 'package:ekpssprep/data/questions.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('three videos a module a day, and the last paid question stays locked',
      () async {
    final mod = qMods.first;
    final size = questionModuleSizes[mod] ?? 0;
    final cap = size - IAPConfig.freeCountFor(size);
    expect(await adGrantsLeft(mod), 3);
    var total = 0;
    for (var i = 0; i < 3; i++) {
      total += await grantSectionUnlocks(mod);
    }
    expect(await adGrantsLeft(mod), 0);
    expect(await grantSectionUnlocks(mod), 0, reason: 'fourth video is refused');
    final pct = cap * 40 ~/ 100;
    expect(total <= pct, isTrue,
        reason: 'rewarded videos stop at 40% of the module paid questions');
    expect(total < cap, isTrue,
        reason: 'the last paid question in the module stays locked');
  });

  test('a small module cannot be opened by repeated videos', () async {
    // A module of 10 paid questions: 40% is 4, so three videos open 4 and six
    // stay locked.
    expect(adRoomFor(10, 0), 4);
    expect(adRoomFor(10, 4), 0);
    // The smallest real module obeys the same ceiling.
    final mod = questionModuleSizes.keys.reduce(
        (a, b) => questionModuleSizes[a]! <= questionModuleSizes[b]! ? a : b);
    final size = questionModuleSizes[mod]!;
    final cap = size - IAPConfig.freeCountFor(size);
    var total = 0;
    for (var i = 0; i < 3; i++) {
      total += await grantSectionUnlocks(mod);
    }
    expect(total <= cap * 40 ~/ 100, isTrue,
        reason: 'rewarded videos stop at 40% of the paid questions');
    expect(total < cap, isTrue, reason: 'never the whole module');
  });

  test('an ad buys nothing when only the last paid question is left', () {
    expect(adRoomFor(26, 25), 0);
    expect(adRoomFor(26, 10), 0, reason: '40% of 26 paid questions is already open');
    expect(adRoomFor(26, 5), 5);
    expect(adRoomFor(1, 0), 0);
    expect(adRoomFor(0, 0), 0);
  });
}
