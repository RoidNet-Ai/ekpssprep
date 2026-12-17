/// In-app purchases through RevenueCat. Nothing is created in the stores or
/// in RevenueCat by this code: product ids, entitlements and offerings are
/// set up in the dashboards and read at runtime.
///
/// SDK keys are this app's own RevenueCat public keys (read from the project
/// on 2026-12-17). A public key is made to ship inside the app: it can only
/// read this project's offerings, never the account. A build can still
/// override them with `--dart-define=RC_ANDROID_KEY=goog_xxx`, and an empty
/// define falls back to the built-in key instead of blanking it.
class IAPConfig {
  static const String _androidDefine = String.fromEnvironment('RC_ANDROID_KEY');
  static const String _iosDefine = String.fromEnvironment('RC_IOS_KEY');
  static const String _androidBuiltIn = 'goog_rOPkDvMpQOzSANqWyUPrjqHefJq';
  static const String _iosBuiltIn = 'appl_nDftYQOXZxhoyhUmsbwSpQqPwLh';

  static const String rcAndroidKey =
      _androidDefine == '' ? _androidBuiltIn : _androidDefine;
  static const String rcIosKey = _iosDefine == '' ? _iosBuiltIn : _iosDefine;

  // Store product ids: com.roidnet.<app>.<product>
  static const String proWeeklyId = 'com.roidnet.ekpssprep.pro_weekly';
  static const String proMonthlyId = 'com.roidnet.ekpssprep.pro_monthly';
  static const String proYearlyId = 'com.roidnet.ekpssprep.pro_yearly';
  static const String proLifetimeId = 'com.roidnet.ekpssprep.pro_lifetime';

  // Welcome-offer products (RevenueCat offering `welcome`), same entitlement.
  static const String proYearlyDiscountId =
      'com.roidnet.ekpssprep.pro_yrdisc';
  static const String proLifetimeDiscountId =
      'com.roidnet.ekpssprep.pro_lifetime_discount';

  static const Set<String> allProductIds = {
    proWeeklyId,
    proMonthlyId,
    proYearlyId,
    proLifetimeId,
    proYearlyDiscountId,
    proLifetimeDiscountId,
  };

  /// RevenueCat entitlement attached to every product above.
  static const String entitlementPro = 'pro';

  /// Mirrors of the entitlement, readable offline by UI and AdService.
  static const String proStatusKey = 'is_pro';
  static const String premiumStatusKey = 'is_premium'; // ads off

  /// Free tier: 35% of every module, rounded and capped at
  /// [freeQuestionsPerModule], the share the owner set for every app. The rest
  /// of a module is Pro. A rewarded video adds 10 more questions
  /// to one module for the rest of the calendar day.
  static const int freeQuestionsPerModule = 100;

  /// Questions a free user may open in a module of [n] questions: 35% of the
  /// module, rounded to the nearest question and capped at
  /// [freeQuestionsPerModule]. Integer arithmetic on purpose: (n * 0.35).round()
  /// turns 10 into 3, because 0.35 is stored as 0.34999... and 3.5 rounds down.
  static int freeCountFor(int n) {
    if (n <= 0) return 0;
    final c = (n * 35 + 50) ~/ 100;
    return c < freeQuestionsPerModule ? c : freeQuestionsPerModule;
  }
}
