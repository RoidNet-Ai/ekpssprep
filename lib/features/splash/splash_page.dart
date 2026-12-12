import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n/strings.dart';
import '../../core/theme/app_theme.dart';

/// Standard RoidNet boot screen: brand, an indeterminate bar and a localized
/// status line. It is drawn for as long as the app needs to read the flag that
/// decides the next screen, and not one millisecond longer.
///
/// The previous version ran a six-step bar at 220 ms each and then padded to a
/// 1800 ms minimum before it even looked for the flag, so every cold start
/// spent 1.8 seconds watching progress that measured nothing. Because the
/// Android launch window is drawn first, that padding also made the start read
/// as two splash screens. Nothing here waits on the network: main() starts
/// Firebase, RevenueCat and AdMob without awaiting them, and the only fact the
/// first screen needs is the onboarded flag, which is already in the cache
/// main() loaded before runApp.
class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> {
  @override
  void initState() {
    super.initState();
    _boot();
  }

  Future<void> _boot() async {
    // SharedPreferences is already open (main() awaited it before runApp), so
    // this resolves from the cache in the same frame.
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    final onboarded = prefs.getBool('onboarded') ?? false;
    if (!mounted) return;
    context.go(onboarded ? '/home' : '/onboarding');
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.deep, scheme.primary],
          ),
        ),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(28),
                child: Image.asset(
                  'assets/icon/icon.png',
                  width: 112,
                  height: 112,
                ),
              ),
              const SizedBox(height: 20),
              Text(
                context.t('appName'),
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                context.t('appTagline'),
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(color: Colors.white70),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),
              SizedBox(
                width: 180,
                child: LinearProgressIndicator(
                  backgroundColor: Colors.white24,
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                context.t('loading'),
                style: Theme.of(context).textTheme.labelMedium
                    ?.copyWith(color: Colors.white70),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
