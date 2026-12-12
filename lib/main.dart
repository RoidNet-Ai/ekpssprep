import 'dart:async';

import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/services/ad_service.dart';
import 'core/services/firebase_service.dart';
import 'core/services/purchase_service.dart';
import 'core/store/app_store.dart';
import 'core/theme/app_theme.dart';

class _AdLifecycle extends WidgetsBindingObserver {
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) AdService.onAppPaused();
    if (state == AppLifecycleState.resumed) AdService.onAppResumed();
  }
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final opens = (prefs.getInt('open_count') ?? 0) + 1;
  await prefs.setInt('open_count', opens);
  // Only the cached entitlement is read before the first frame. Firebase,
  // RevenueCat and AdMob all talk to the network, so they start afterwards:
  // the app must paint instantly.
  await PurchaseService.initLocal();
  // A build error is a bug report for us, not a screen for a student: the
  // diagnostic card (exception text, stack, file paths) is for debug builds
  // only. A shipped build shows the app's own colour and nothing else.
  ErrorWidget.builder = (details) =>
      kDebugMode ? _BuildErrorCard(details) : const _BuildErrorSilent();
  runApp(
    ProviderScope(
      overrides: [prefsProvider.overrideWithValue(prefs)],
      child: const RoidnetApp(),
    ),
  );
  WidgetsBinding.instance.addObserver(_AdLifecycle());
  unawaited(FirebaseService.init());
  unawaited(PurchaseService.initRemote());
  unawaited(AdService.init());
  if (opens == 3) {
    // Smart review prompt: 3rd open, a few seconds after launch.
    Future.delayed(const Duration(seconds: 3), () async {
      final r = InAppReview.instance;
      if (await r.isAvailable()) await r.requestReview();
    });
  }
}

/// What a shipped build shows when a widget fails to build: the app's own
/// surface, no exception text, no stack, no file paths. A student sees a panel
/// in the app's colour instead of a grey box or a crash report they cannot act
/// on.
class _BuildErrorSilent extends StatelessWidget {
  const _BuildErrorSilent();

  @override
  Widget build(BuildContext context) {
    return const Directionality(
      textDirection: TextDirection.ltr,
      child: ColoredBox(color: AppColors.deep),
    );
  }
}

/// Debug only: replaces Flutter's grey box with the cause and the first frames
/// of the stack, so the next grey screen in development is a report. Never
/// compiled into a release build's error path.
class _BuildErrorCard extends StatelessWidget {
  const _BuildErrorCard(this.details);
  final FlutterErrorDetails details;

  @override
  Widget build(BuildContext context) {
    final stack = details.stack?.toString().split('\n').take(6).join('\n') ?? '';
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Container(
        color: const Color(0xFFFDF3E7),
        alignment: Alignment.topLeft,
        padding: const EdgeInsets.fromLTRB(14, 40, 14, 14),
        child: SingleChildScrollView(
          child: Text(
            'Build error\n\n${details.exceptionAsString()}\n\n$stack',
            style: const TextStyle(
              fontSize: 12,
              height: 1.35,
              color: Color(0xFF7A1F1F),
            ),
          ),
        ),
      ),
    );
  }
}
