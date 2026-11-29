/// Unified app configuration. All app-specific metadata and external links
/// live here; nothing is hardcoded elsewhere (RoidNet standards).
class AppConfig {
  static const String appNameEn = 'EKPSS Prep: Practice Questions';
  static const String appNameAr = 'EKPSS تحضير: أسئلة وتجارب';
  static const String packageName = 'com.roidnet.ekpssprep';

  static String get packageSuffix =>
      packageName.replaceFirst('com.roidnet.', '');

  // Feature flags (hooks ready; no live third-party keys in this build).
  static const bool supportsHuawei = false;
  static const bool isReligiousApp = false;
  static const bool firebaseEnabled = true; // project roidnet-ai
  static const String feedbackCollection = 'feedback';
  static const String configCollection = 'config';
  static const String appControlDoc = 'app_control';
  static const bool adsEnabled = true; // AdMob: banner + interstitial, UMP
  static const bool iapEnabled = true; // RevenueCat; inert without an SDK key

  static String get privacyPolicyUrl =>
      'https://roidnet.com/links/app-privacy.html?utm_source=$packageSuffix';
  static String get termsOfUseUrl =>
      'https://roidnet.com/links/app-terms.html?utm_source=$packageSuffix';
  static String get ourAppsUrl =>
      'https://roidnet.com/links/apps.html?utm_source=$packageSuffix';

  // Branding & contacts
  static const String roidnetUrl = 'https://roidnet.com/';
  static const String supportEmail = 'info@roidnet.com';
  static const String developerName = 'RoidNet';

  static const String appStoreId = '';
  static String get appStoreUrl => 'https://apps.apple.com/app/id$appStoreId';
  static String get playStoreUrl =>
      'https://play.google.com/store/apps/details?id=$packageName';
}
