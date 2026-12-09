import 'package:flutter_test/flutter_test.dart';
import 'package:ekpssprep/core/config/iap_config.dart';

void main() {
  test('free tier is 35% of a module, rounded, capped at 100', () {
    expect(IAPConfig.freeCountFor(1000), 100);
    expect(IAPConfig.freeCountFor(286), 100);
    expect(IAPConfig.freeCountFor(100), 35);
    expect(IAPConfig.freeCountFor(250), 88);
    expect(IAPConfig.freeCountFor(30), 11);
    expect(IAPConfig.freeCountFor(0), 0);
  });
}
