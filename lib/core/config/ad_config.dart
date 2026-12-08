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

  static const bool tagForChildDirectedTreatment = false;
  static const String maxAdContentRating = 'G';
}
