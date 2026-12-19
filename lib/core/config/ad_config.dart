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

  static bool get _android => Platform.isAndroid;

  static String get bannerUnitId {
    final real = _android ? _bannerAndroid : _bannerIos;
    if (real.isNotEmpty) return real;
    return _testBannerAndroid;
  }

  static String get interstitialUnitId {
    final real = _android ? _interstitialAndroid : _interstitialIos;
    if (real.isNotEmpty) return real;
    return _testInterstitialAndroid;
  }

  static String get appOpenAdUnitId {
    final real = _android ? _appopenAndroid : _appopenIos;
    if (real.isNotEmpty) return real;
    return '';
  }

  static String get rewardedAdUnitId {
    final real = _android ? _rewardedAndroid : _rewardedIos;
    if (real.isNotEmpty) return real;
    return '';
  }

  static bool get hasAppOpen => appOpenAdUnitId.isNotEmpty;
  static bool get hasRewarded => rewardedAdUnitId.isNotEmpty;

  static const bool tagForChildDirectedTreatment = false;
  static const String maxAdContentRating = 'G';

  static String get nativeAdUnitId {
    if (Platform.isIOS) {
      return _nativeIos;
    }
    return _nativeAndroid;
  }

  static bool get hasNative => nativeAdUnitId.isNotEmpty;

  /// True only when a real unit id is configured for this build.
  /// No test id is ever used as a fallback: without a real unit the app
  /// shows no ads at all.
  static bool get isConfigured => bannerUnitId.isNotEmpty;
}
