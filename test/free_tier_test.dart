import 'package:flutter_test/flutter_test.dart';
import 'package:ekpssprep/core/config/iap_config.dart';

void main() {
  test('free tier is a fixed 100 questions per module, not a share of it', () {
    expect(IAPConfig.freeCountFor(1000), 100);
    expect(IAPConfig.freeCountFor(100), 100);
    expect(IAPConfig.freeCountFor(250), 100);
    expect(IAPConfig.freeCountFor(30), 30);
    expect(IAPConfig.freeCountFor(0), 0);
  });
}
