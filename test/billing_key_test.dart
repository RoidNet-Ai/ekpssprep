import 'package:flutter_test/flutter_test.dart';
import 'package:ekpssprep/core/config/iap_config.dart';

/// The paywall is dead without a RevenueCat key in the build: the SDK never
/// configures and no price can be shown. These are this app's own public keys,
/// read from the RevenueCat project (Ekpssprep) on 2026-12-17.
void main() {
  test('the build carries this app\'s RevenueCat public keys', () {
    expect(IAPConfig.rcAndroidKey, 'goog_rOPkDvMpQOzSANqWyUPrjqHefJq');
    expect(IAPConfig.rcIosKey, 'appl_nDftYQOXZxhoyhUmsbwSpQqPwLh');
  });

  test('the product ids are the ones RevenueCat and the stores carry', () {
    expect(IAPConfig.proWeeklyId, 'com.roidnet.ekpssprep.pro_weekly');
    expect(IAPConfig.proYearlyId, 'com.roidnet.ekpssprep.pro_yearly');
    expect(IAPConfig.entitlementPro, 'pro');
  });
}
