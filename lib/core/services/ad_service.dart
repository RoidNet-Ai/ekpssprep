import 'dart:async';

import 'dart:io' show Platform;

import 'package:app_tracking_transparency/app_tracking_transparency.dart';
import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config/ad_config.dart';
import '../config/app_config.dart';
import '../config/iap_config.dart';
import 'purchase_service.dart';

/// AdMob with UMP consent. Ads start only after the consent flow finishes.
/// Formats: adaptive banner and interstitial. Premium users see no ads.
class AdService {
  AdService._();

  static bool _initialized = false;
  static bool _trackingDenied = false;
  static bool _canRequest = false;
  static Future<void>? _initFuture;
  static InterstitialAd? _interstitial;
  static bool _loading = false;
  static int _retry = 2;
  static DateTime? _lastShown;
  static final DateTime _startedAt = DateTime.now();
  static AppOpenAd? _appOpen;
  static bool _aoLoading = false;

  /// When the last full-screen ad closed. No other full-screen ad may follow
  /// within [_suppressWindow]: AdMob does not allow an app-open ad to answer
  /// another ad's dismissal, and stacked full-screen ads are what get
  /// accounts limited.
  static DateTime? _lastAdClosedAt;
  static DateTime? _pausedAt;
  static const Duration _suppressWindow = Duration(seconds: 60);
  static const Duration _minBackground = Duration(seconds: 30);

  /// True while the suppression window is open.
  static bool get suppressed {
    final t = _lastAdClosedAt;
    return t != null && DateTime.now().difference(t) < _suppressWindow;
  }

  /// Test hook: pretend a full-screen ad just closed.
  @visibleForTesting
  static void debugMarkAdClosed() => _lastAdClosedAt = DateTime.now();

  /// The whole app-open decision, as a pure function so it can be tested.
  /// [coldStart] is a first launch of the process; otherwise the app has to
  /// have been in the background for [_minBackground] and no other ad may have
  /// closed inside [_suppressWindow].
  @visibleForTesting
  static bool appOpenAllowed({
    required DateTime now,
    DateTime? pausedAt,
    DateTime? lastAdClosedAt,
    bool coldStart = false,
  }) {
    if (lastAdClosedAt != null &&
        now.difference(lastAdClosedAt) < _suppressWindow) {
      return false;
    }
    if (coldStart) return true;
    if (pausedAt == null) return false;
    return now.difference(pausedAt) >= _minBackground;
  }

  static const _interDayKey = 'ad_inter_day';
  static const _interCountKey = 'ad_inter_count';
  static const _aoLastKey = 'ad_ao_last';
  static const _aoDayKey = 'ad_ao_day';
  static const _aoCountKey = 'ad_ao_count';

  static String _today() {
    final n = DateTime.now();
    return '${n.year}-${n.month.toString().padLeft(2, '0')}-${n.day.toString().padLeft(2, '0')}';
  }

  static Future<bool> _underDayCap(String dayKey, String countKey, int maxPerDay) async {
    final p = await SharedPreferences.getInstance();
    final c = p.getString(dayKey) == _today() ? (p.getInt(countKey) ?? 0) : 0;
    return c < maxPerDay;
  }

  static Future<void> _bumpDay(String dayKey, String countKey) async {
    final p = await SharedPreferences.getInstance();
    final c = p.getString(dayKey) == _today() ? (p.getInt(countKey) ?? 0) : 0;
    await p.setString(dayKey, _today());
    await p.setInt(countKey, c + 1);
  }

  static final ValueNotifier<bool> ready = ValueNotifier(false);

  /// Set by widget and screenshot tests: no plugin calls, no ads.
  static bool disabled = false;

  static bool get canRequestAds =>
      !disabled && AppConfig.adsEnabled && _initialized && _canRequest;

  static Future<bool> isPremium() async {
    if (PurchaseService.state.value.pro) return true;
    final p = await SharedPreferences.getInstance();
    return p.getBool(IAPConfig.premiumStatusKey) ?? false;
  }

  static Future<void> init() {
    if (disabled || !AppConfig.adsEnabled) return Future.value();
    if (_initialized) return Future.value();
    // A failed attempt must not latch: when the SDK did not come up, drop the
    // memoised future so the next call (any widget's initState, a resume) tries
    // again instead of returning the dead one.
    return _initFuture ??= _doInit().whenComplete(() {
      if (!_initialized) _initFuture = null;
    });
  }

  static Future<void> _doInit() async {
    try {
      await MobileAds.instance.updateRequestConfiguration(
        RequestConfiguration(
          ageRestrictedTreatment: AdConfig.tagForChildDirectedTreatment
              ? AgeRestrictedTreatment.child
              : AgeRestrictedTreatment.unspecified,
          maxAdContentRating: MaxAdContentRating.g,
        ),
      );
      final done = Completer<void>();
      ConsentInformation.instance.requestConsentInfoUpdate(
        ConsentRequestParameters(),
        () async {
          await ConsentForm.loadAndShowConsentFormIfRequired((_) {
            if (!done.isCompleted) done.complete();
          });
        },
        (error) {
          debugPrint('UMP: ${error.message}');
          if (!done.isCompleted) done.complete();
        },
      );
      await done.future.timeout(const Duration(seconds: 20), onTimeout: () {});
      await _initializeAds(0);
    } catch (e) {
      debugPrint('AdService init: $e');
    }
  }

  /// Consent can come back false on the first check (the UMP state is not ready
  /// yet on a cold start) and a failed SDK init is usually transient. Either one
  /// used to end ad loading for the whole session, so re-check canRequestAds()
  /// and retry initialize with backoff; only a successful initialize sets
  /// _initialized and ready, so a failed attempt never latches a "done" flag.
  static Future<void> _initializeAds(int attempt) async {
    if (_initialized) return;
    var allowed = false;
    try {
      allowed = await ConsentInformation.instance.canRequestAds();
    } catch (e) {
      debugPrint('canRequestAds: $e');
    }
    _canRequest = allowed;
    if (!allowed) {
      if (attempt < 4) {
        await Future<void>.delayed(Duration(seconds: 3 * (attempt + 1)));
        return _initializeAds(attempt + 1);
      }
      debugPrint('Ads: consent not granted after ${attempt + 1} checks');
      return;
    }
    try {
      if (attempt == 0) await _askTracking();
      await MobileAds.instance.initialize();
      _initialized = true;
      ready.value = true;
      if (!await isPremium()) {
        _loadInterstitial();
        unawaited(_loadAppOpen());
      }
    } catch (e) {
      debugPrint('MobileAds init failed: $e');
      if (attempt < 4) {
        await Future<void>.delayed(Duration(seconds: 3 * (attempt + 1)));
        return _initializeAds(attempt + 1);
      }
    }
  }

  /// iOS App Tracking Transparency prompt, shown before ads start. When the
  /// user denies, ads are requested as non-personalized.
  static Future<void> _askTracking() async {
    if (kIsWeb || !Platform.isIOS) return;
    try {
      var s = await AppTrackingTransparency.trackingAuthorizationStatus;
      if (s == TrackingStatus.notDetermined) {
        // The system ignores the prompt if the app is not active yet.
        await Future<void>.delayed(const Duration(milliseconds: 1200));
        s = await AppTrackingTransparency.requestTrackingAuthorization();
      }
      _trackingDenied =
          s == TrackingStatus.denied || s == TrackingStatus.restricted;
    } catch (e) {
      debugPrint('ATT: $e');
      _trackingDenied = true;
    }
  }

  /// Ad request used by every format: non-personalized when tracking is denied.
  static AdRequest get adRequest =>
      AdRequest(nonPersonalizedAds: _trackingDenied);

  /// Settings link so users can change their privacy choices.
  static Future<bool> privacyOptionsRequired() async {
    if (disabled) return false;
    if (!AppConfig.adsEnabled) return false;
    return await ConsentInformation.instance
            .getPrivacyOptionsRequirementStatus() ==
        PrivacyOptionsRequirementStatus.required;
  }

  static void showPrivacyOptions() {
    ConsentForm.showPrivacyOptionsForm((e) {
      if (e != null) debugPrint('UMP options: ${e.message}');
    });
  }

  static void _loadInterstitial() {
    if (!canRequestAds || _loading || _interstitial != null) return;
    _loading = true;
    InterstitialAd.load(
      adUnitId: AdConfig.interstitialUnitId,
      request: adRequest,
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _interstitial = ad;
          _loading = false;
          _retry = 2;
        },
        onAdFailedToLoad: (e) {
          _loading = false;
          Future.delayed(Duration(seconds: _retry), _loadInterstitial);
          _retry = (_retry * 2).clamp(2, 64);
        },
      ),
    );
  }

  /// Shows an interstitial at a natural break: at most once every 3 minutes,
  /// 4 per day, and never in the first 90 seconds of a session.
  static Future<void> maybeShowInterstitial() async {
    if (!canRequestAds || await isPremium()) return;
    if (DateTime.now().difference(_startedAt).inSeconds < 90) return;
    if (!await _underDayCap(_interDayKey, _interCountKey, 4)) return;
    final ad = _interstitial;
    final last = _lastShown;
    if (ad == null) {
      _loadInterstitial();
      return;
    }
    if (last != null &&
        DateTime.now().difference(last) < const Duration(minutes: 3)) {
      return;
    }
    if (suppressed) return; // another full-screen ad just closed
    _interstitial = null;
    await _bumpDay(_interDayKey, _interCountKey);
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (a) {
        a.dispose();
        _lastAdClosedAt = DateTime.now();
        _loadInterstitial();
      },
      onAdFailedToShowFullScreenContent: (a, e) {
        a.dispose();
        _lastAdClosedAt = DateTime.now();
        _loadInterstitial();
      },
    );
    _lastShown = DateTime.now();
    await ad.show();
  }

  // ---------------- app open (capped) ----------------

  static Future<void> onAppPaused() {
    _pausedAt = DateTime.now();
    return _loadAppOpen();
  }

  /// Loads an app-open ad ahead of time so returning to the app never waits on
  /// a download. Caps are checked here, before any request goes out.
  static Future<void> _loadAppOpen() async {
    if (!canRequestAds || !AdConfig.hasAppOpen) return;
    if (await isPremium()) return;
    if (!await _underDayCap(_aoDayKey, _aoCountKey, 3)) return;
    final p = await SharedPreferences.getInstance();
    final last = p.getInt(_aoLastKey) ?? 0;
    if (DateTime.now().millisecondsSinceEpoch - last < 4 * 3600 * 1000) return;
    if (_appOpen != null || _aoLoading) return;
    _aoLoading = true;
    AppOpenAd.load(
      adUnitId: AdConfig.appOpenAdUnitId,
      request: adRequest,
      adLoadCallback: AppOpenAdLoadCallback(
        onAdLoaded: (ad) {
          _appOpen = ad;
          _aoLoading = false;
        },
        onAdFailedToLoad: (_) {
          _appOpen = null;
          _aoLoading = false;
        },
      ),
    );
  }

  static Future<void> onAppResumed() async {
    if (!canRequestAds) return;
    final ad = _appOpen;
    _appOpen = null;
    if (ad == null) return;
    if (await isPremium()) {
      ad.dispose();
      return;
    }
    final now = DateTime.now();
    final pausedAt = _pausedAt;
    _pausedAt = null;
    if (!appOpenAllowed(now: now, pausedAt: pausedAt, lastAdClosedAt: _lastAdClosedAt)) {
      ad.dispose();
      return; // never answer another ad, and never fire on a quick switch
    }
    final last = _lastShown;
    if (last != null &&
        now.difference(last) < const Duration(seconds: 60)) {
      ad.dispose();
      return; // never stack two full-screen ads
    }
    final p = await SharedPreferences.getInstance();
    await p.setInt(_aoLastKey, DateTime.now().millisecondsSinceEpoch);
    await _bumpDay(_aoDayKey, _aoCountKey);
    _lastShown = DateTime.now();
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (a) {
        a.dispose();
        _lastAdClosedAt = DateTime.now();
      },
      onAdFailedToShowFullScreenContent: (a, _) {
        a.dispose();
        _lastAdClosedAt = DateTime.now();
      },
    );
    ad.show();
  }

  // ---------------- rewarded (strictly opt-in) ----------------

  /// Called only from an explicit button tap. [onEarned] fires exclusively
  /// from the SDK reward callback. Returns true when the ad was shown.
  static Future<bool> showRewarded({required void Function() onEarned}) async {
    if (!canRequestAds || !AdConfig.hasRewarded || await isPremium()) {
      return false;
    }
    final completer = Completer<bool>();
    var done = false;
    void finish(bool v) {
      if (done) return;
      done = true;
      if (!completer.isCompleted) completer.complete(v);
    }

    RewardedAd.load(
      adUnitId: AdConfig.rewardedAdUnitId,
      request: adRequest,
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          ad.fullScreenContentCallback = FullScreenContentCallback(
            onAdDismissedFullScreenContent: (a) {
              a.dispose();
              _lastAdClosedAt = DateTime.now();
              finish(true);
            },
            onAdFailedToShowFullScreenContent: (a, _) {
              a.dispose();
              _lastAdClosedAt = DateTime.now();
              finish(false);
            },
          );
          ad.show(onUserEarnedReward: (a, r) => onEarned());
        },
        onAdFailedToLoad: (_) => finish(false),
      ),
    );
    return completer.future;
  }
}
