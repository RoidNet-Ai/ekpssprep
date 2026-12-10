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
    expect(total <= cap - 1, isTrue,
        reason: 'the last paid question in the module stays locked');
  });

  test('an ad buys nothing when only the last paid question is left', () {
    expect(adRoomFor(26, 25), 0);
    expect(adRoomFor(26, 20), 5);
    expect(adRoomFor(1, 0), 0);
    expect(adRoomFor(0, 0), 0);
  });
}
