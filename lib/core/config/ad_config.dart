import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';

/// AdMob wiring. Muhammad creates this app's AdMob app and units and sends
/// the IDs as a file; until they are pasted below, release builds keep
/// serving Google's public test units so nothing breaks or misattributes.
class AdConfig {
  // Real IDs come from CI secrets via dart-define (never committed).
  // --dart-define=ADMOB_BANNER_ANDROID=... etc. Empty define = test units.
  static const String admobAppIdAndroid = '';
  static const String admobAppIdIos = '';

  static const String _bannerAndroid =
      String.fromEnvironment('ADMOB_BANNER_ANDROID');
  static const String _interstitialAndroid =
      String.fromEnvironment('ADMOB_INTERSTITIAL_ANDROID');
  static const String _bannerIos =
      String.fromEnvironment('ADMOB_BANNER_IOS');
  static const String _interstitialIos =
      String.fromEnvironment('ADMOB_INTERSTITIAL_IOS');

  // Google public test units.
  static const String _testBannerAndroid =
      'ca-app-pub-3940256099942544/6300978111';
  static const String _testInterstitialAndroid =
      'ca-app-pub-3940256099942544/1033173712';
  static const String _testBannerIos = 'ca-app-pub-3940256099942544/2934735716';
  static const String _testInterstitialIos =
      'ca-app-pub-3940256099942544/4411468910';

  static const String _appopenAndroid =
      String.fromEnvironment('ADMOB_APPOPEN_ANDROID');
  static const String _appopenIos = String.fromEnvironment('ADMOB_APPOPEN_IOS');
  static const String _rewardedAndroid =
      String.fromEnvironment('ADMOB_REWARDED_ANDROID');
  static const String _rewardedIos =
      String.fromEnvironment('ADMOB_REWARDED_IOS');
  static const String _nativeAndroid =
      String.fromEnvironment('ADMOB_NATIVE_ANDROID');
  static const String _nativeIos = String.fromEnvironment('ADMOB_NATIVE_IOS');

  static const String _testNativeAndroid =
      'ca-app-pub-3940256099942544/2247696110';
  static const String _testNativeIos = 'ca-app-pub-3940256099942544/3986624511';

  static const String _testAppOpenAndroid =
      'ca-app-pub-3940256099942544/9257395921';
  static const String _testAppOpenIos =
      'ca-app-pub-3940256099942544/5575463023';
  static const String _testRewardedAndroid =
      'ca-app-pub-3940256099942544/5224354917';
  static const String _testRewardedIos =
      'ca-app-pub-3940256099942544/1712485313';

  static bool get _android => Platform.isAndroid;

  static String get bannerUnitId {
    final real = _android ? _bannerAndroid : _bannerIos;
    if (kReleaseMode && real.isNotEmpty) return real;
    return _android ? _testBannerAndroid : _testBannerIos;
  }

  static String get interstitialUnitId {
    final real = _android ? _interstitialAndroid : _interstitialIos;
    if (kReleaseMode && real.isNotEmpty) return real;
    return _android ? _testInterstitialAndroid : _testInterstitialIos;
  }

  static String get appOpenAdUnitId {
    final real = _android ? _appopenAndroid : _appopenIos;
    if (kReleaseMode && real.isNotEmpty) return real;
    return _android ? _testAppOpenAndroid : _testAppOpenIos;
  }

  static String get rewardedAdUnitId {
    final real = _android ? _rewardedAndroid : _rewardedIos;
    if (kReleaseMode && real.isNotEmpty) return real;
    return _android ? _testRewardedAndroid : _testRewardedIos;
  }

  static bool get hasAppOpen => appOpenAdUnitId.isNotEmpty;
  static bool get hasRewarded => rewardedAdUnitId.isNotEmpty;

  static const bool tagForChildDirectedTreatment = false;
  static const String maxAdContentRating = 'G';

  static String get nativeAdUnitId {
    if (Platform.isIOS) {
      return _nativeIos.isNotEmpty ? _nativeIos : _testNativeIos;
    }
    return _nativeAndroid.isNotEmpty ? _nativeAndroid : _testNativeAndroid;
  }

  static bool get hasNative => nativeAdUnitId.isNotEmpty;
}
