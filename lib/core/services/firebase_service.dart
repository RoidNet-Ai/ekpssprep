
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';

import '../config/app_config.dart';

/// Firebase start-up: Analytics and Crashlytics. If Firebase cannot start
/// (offline first run, missing config), the app keeps working without it.
class FirebaseService {
  FirebaseService._();
  static bool ready = false;

  static Future<void> init() async {
    if (!AppConfig.firebaseEnabled || kIsWeb) return;
    try {
      await Firebase.initializeApp();
      ready = true;
      FlutterError.onError = (details) {
        FlutterError.presentError(details);
        FirebaseCrashlytics.instance.recordFlutterFatalError(details);
      };
      PlatformDispatcher.instance.onError = (error, stack) {
        FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
        return true;
      };
      await FirebaseCrashlytics.instance.setCrashlyticsCollectionEnabled(
        !kDebugMode,
      );
      await FirebaseAnalytics.instance.setAnalyticsCollectionEnabled(
        !kDebugMode,
      );
      await FirebaseAnalytics.instance.logAppOpen();
    } catch (e) {
      debugPrint('Firebase init: $e');
    }
  }

  /// Logs an analytics event. Never throws and never carries zakat amounts.
  static void event(String name, [Map<String, Object>? params]) {
    if (!ready) return;
    FirebaseAnalytics.instance
        .logEvent(name: name, parameters: params)
        .catchError((_) {});
  }
}
