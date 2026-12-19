import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config/app_config.dart';
import '../config/iap_config.dart';

/// A screenshot capture build opens the whole app, so the store images show the
/// real lessons, question banks and answered states instead of rows with a lock
/// on them. Only the capture workflow passes this define; a release build never
/// sets it, so shipped users are gated exactly as before.
const bool captureUnlocked =
    bool.fromEnvironment('SHOTS_UNLOCKED') && !kReleaseMode;

class ProState {
  const ProState({this.pro = false});
  final bool pro;
}

enum PurchaseOutcome { success, cancelled, failed, unavailable }

/// RevenueCat subscriptions (weekly / monthly / yearly) plus a lifetime
/// one-time purchase. All grant the single `pro` entitlement.
///
/// Pro is true only from a real entitlement: the one this device last saw in
/// the cache, or the one the store just confirmed. It used to open whenever the
/// store was not configured, so a build that shipped without a RevenueCat key
/// handed every install the paid app for free. A device that cannot reach
/// billing now stays on the free tier; the paywall says the purchase failed
/// instead of pretending the content is bought.
class PurchaseService {
  PurchaseService._();

  static final ValueNotifier<ProState> state = ValueNotifier(const ProState());
  static bool disabled = false; // tests
  static bool _configured = false;

  /// Test hook: pretend the store is configured, so the free tier is active
  /// in widget tests and screenshots.
  @visibleForTesting
  static bool debugConfigured = false;

  /// True when a SDK key is present and purchases can work.
  static bool get available =>
      !disabled && AppConfig.iapEnabled && (_configured || debugConfigured);

  /// Locked content stays locked when billing cannot be reached: only a cached
  /// or freshly confirmed entitlement unlocks it. [captureUnlocked] is a
  /// build-time define that only the screenshot capture workflow passes.
  static bool get proUnlocked => captureUnlocked || state.value.pro;

  /// Fast, local-only start-up: restores the cached entitlement so the first
  /// frame already knows whether the user is Pro. Safe to await before runApp.
  static Future<void> initLocal() async {
    final prefs = await SharedPreferences.getInstance();
    state.value = ProState(pro: prefs.getBool(IAPConfig.proStatusKey) ?? false);
  }

  /// Slow start-up: configures RevenueCat and refreshes the entitlement over
  /// the network. Never await this before the first frame.
  static Future<void> initRemote() async {
    if (disabled || !AppConfig.iapEnabled) return;
    final key = Platform.isIOS ? IAPConfig.rcIosKey : IAPConfig.rcAndroidKey;
    if (key.isEmpty) return;
    try {
      await Purchases.configure(PurchasesConfiguration(key));
      _configured = true;
      Purchases.addCustomerInfoUpdateListener(_apply);
      _apply(await Purchases.getCustomerInfo());
    } catch (e) {
      debugPrint('Purchases init: $e');
    }
  }

  static Future<void> _apply(CustomerInfo info) async {
    final pro = info.entitlements.active.containsKey(IAPConfig.entitlementPro);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(IAPConfig.proStatusKey, pro);
    await prefs.setBool(IAPConfig.premiumStatusKey, pro);
    state.value = ProState(pro: pro);
  }

  /// Local restore plus the remote refresh, for callers that want both.
  static Future<void> init() async {
    await initLocal();
    await initRemote();
  }

  /// Test hook: replaces the store call, including for the timeout test.
  @visibleForTesting
  static Future<Offerings?> Function()? offeringsOverride;

  /// Never waits on the store forever: a stalled RevenueCat call returns null
  /// after [timeout] so whatever screen asked can carry on. This is the guard
  /// for the last onboarding button, which used to sit disabled forever when
  /// getOfferings() never came back.
  static Future<Offerings?> offerings({
    Duration timeout = const Duration(seconds: 5),
  }) async {
    final override = offeringsOverride;
    if (override != null) {
      try {
        return await override().timeout(timeout);
      } catch (e) {
        debugPrint('Offerings (override): $e');
        return null;
      }
    }
    if (!available) return null;
    try {
      return await Purchases.getOfferings().timeout(timeout);
    } catch (e) {
      debugPrint('Offerings: $e');
      return null;
    }
  }

  static Future<PurchaseOutcome> buy(Package p) async {
    if (!available) return PurchaseOutcome.unavailable;
    try {
      final r = await Purchases.purchase(PurchaseParams.package(p));
      await _apply(r.customerInfo);
      return PurchaseOutcome.success;
    } on PlatformException catch (e) {
      final code = PurchasesErrorHelper.getErrorCode(e);
      return code == PurchasesErrorCode.purchaseCancelledError
          ? PurchaseOutcome.cancelled
          : PurchaseOutcome.failed;
    } catch (_) {
      return PurchaseOutcome.failed;
    }
  }

  /// Returns true when something was restored.
  static Future<bool?> restore() async {
    if (!available) return null;
    try {
      await _apply(await Purchases.restorePurchases());
      return state.value.pro;
    } catch (_) {
      return null;
    }
  }
}
