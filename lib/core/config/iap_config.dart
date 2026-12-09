/// In-app purchases through RevenueCat. Nothing is created in the stores or
/// in RevenueCat by this code: product ids, entitlements and offerings are
/// set up in the dashboards and read at runtime.
///
/// SDK keys are public keys passed at build time:
///   --dart-define=RC_ANDROID_KEY=goog_xxx --dart-define=RC_IOS_KEY=appl_xxx
/// With no key the app runs normally and no purchase prompt can fail.
class IAPConfig {
  static const String rcAndroidKey = String.fromEnvironment('RC_ANDROID_KEY');
  static const String rcIosKey = String.fromEnvironment('RC_IOS_KEY');

  // Store product ids: com.roidnet.<app>.<product>
  static const String proWeeklyId = 'com.roidnet.ekpssprep.pro_weekly';
  static const String proMonthlyId = 'com.roidnet.ekpssprep.pro_monthly';
  static const String proYearlyId = 'com.roidnet.ekpssprep.pro_yearly';
  static const String proLifetimeId = 'com.roidnet.ekpssprep.pro_lifetime';

  static const Set<String> allProductIds = {
    proWeeklyId,
    proMonthlyId,
    proYearlyId,
    proLifetimeId,
  };

  /// RevenueCat entitlement attached to every product above.
  static const String entitlementPro = 'pro';

  /// Mirrors of the entitlement, readable offline by UI and AdService.
  static const String proStatusKey = 'is_pro';
  static const String premiumStatusKey = 'is_premium'; // ads off

  /// Free tier, same model as dgsprep: a fixed number of questions per module,
  /// not a share of it. The first [freeQuestionsPerModule] questions of every
  /// module stay free, the rest is Pro. A rewarded video adds 10 more questions
  /// to one module for the rest of the calendar day.
  static const int freeQuestionsPerModule = 100;
  static int freeCountFor(int moduleSize) =>
      moduleSize < freeQuestionsPerModule ? moduleSize : freeQuestionsPerModule;
}
