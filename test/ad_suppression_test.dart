import 'package:ekpssprep/core/services/ad_service.dart';
import 'package:flutter_test/flutter_test.dart';

/// AdMob policy: an app-open ad must never answer another ad's dismissal, and
/// it must not fire for a quick app switch. Before this, a rewarded video
/// closing returned the app to the foreground and the app-open ad fired right
/// after it.
void main() {
  final now = DateTime(2026, 12, 9, 12, 0, 0);

  test('app open is skipped inside the 60s window after another ad', () {
    expect(
      AdService.appOpenAllowed(
        now: now,
        pausedAt: now.subtract(const Duration(minutes: 5)),
        lastAdClosedAt: now.subtract(const Duration(seconds: 5)),
      ),
      isFalse,
    );
    expect(
      AdService.appOpenAllowed(
        now: now,
        pausedAt: now.subtract(const Duration(minutes: 5)),
        lastAdClosedAt: now.subtract(const Duration(seconds: 90)),
      ),
      isTrue,
    );
  });

  test('app open needs at least 30s in the background', () {
    expect(
      AdService.appOpenAllowed(
        now: now,
        pausedAt: now.subtract(const Duration(seconds: 10)),
      ),
      isFalse,
    );
    expect(
      AdService.appOpenAllowed(now: now, pausedAt: null),
      isFalse,
    );
    expect(
      AdService.appOpenAllowed(
        now: now,
        pausedAt: now.subtract(const Duration(seconds: 45)),
      ),
      isTrue,
    );
  });

  test('cold start is allowed, but not right after another ad', () {
    expect(AdService.appOpenAllowed(now: now, coldStart: true), isTrue);
    expect(
      AdService.appOpenAllowed(
        now: now,
        coldStart: true,
        lastAdClosedAt: now.subtract(const Duration(seconds: 2)),
      ),
      isFalse,
    );
  });

  test('marking an ad closed opens the suppression window', () {
    AdService.debugMarkAdClosed();
    expect(AdService.suppressed, isTrue);
    expect(
      AdService.appOpenAllowed(
        now: DateTime.now(),
        pausedAt: DateTime.now().subtract(const Duration(minutes: 5)),
        lastAdClosedAt: DateTime.now(),
      ),
      isFalse,
    );
  });
}
