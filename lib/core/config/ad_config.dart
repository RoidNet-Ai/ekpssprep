import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';

/// AdMob wiring. Muhammad creates this app's AdMob app and units and sends
/// the IDs as a file; until they are pasted below, release builds keep
/// serving Google's public test units so nothing breaks or misattributes.
class AdConfig {
  // TODO(roidnet): paste real IDs from Muhammad's AdMob file for this app.
  static const String admobAppIdAndroid = '';
  static const String admobAppIdIos = '';

  static const String _bannerAndroid = '';
  static const String _interstitialAndroid = '';
  static const String _bannerIos = '';
  static const String _interstitialIos = '';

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
