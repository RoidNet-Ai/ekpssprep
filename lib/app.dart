import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'core/l10n/strings.dart';
import 'core/store/app_store.dart';
import 'core/theme/app_theme.dart';
import 'features/home/home_page.dart';
import 'features/practice/question_page.dart';
import 'features/onboarding/onboarding_page.dart';
import 'features/paywall/paywall_page.dart';
import 'features/settings/settings_page.dart';
import 'features/splash/splash_page.dart';

final _router = GoRouter(
  initialLocation: '/splash',
  routes: [
    GoRoute(path: '/splash', builder: (_, _) => SplashPage()),
    GoRoute(path: '/home', builder: (_, _) => HomePage()),
    GoRoute(path: '/settings', builder: (_, _) => SettingsPage()),
    GoRoute(
      path: '/question/:id',
      builder: (_, s) => QuestionPage(questionId: s.pathParameters['id']!),
    ),
    GoRoute(
      path: '/paywall',
      builder: (_, s) => PaywallPage(
          source: PaywallSource.values.asNameMap()[s.extra as String?] ??
              PaywallSource.settings),
    ),
    GoRoute(path: '/onboarding', builder: (_, _) => const OnboardingPage()),
  ],
);

class RoidnetApp extends ConsumerWidget {
  const RoidnetApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final app = ref.watch(appProvider);
    final mode = switch (app.themeCode) {
      'light' => ThemeMode.light,
      'dark' || 'contrast' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
    return MaterialApp.router(
      routerConfig: _router,
      onGenerateTitle: (c) => c.t('appName'),
      debugShowCheckedModeBanner: false,
      theme: AppTheme.build(Brightness.light),
      darkTheme: app.themeCode == 'contrast'
          ? AppTheme.contrast()
          : AppTheme.build(Brightness.dark),
      themeMode: mode,
      locale: app.langCode == 'system' ? null : Locale(app.langCode),
      supportedLocales: [for (final c in supportedLangCodes) Locale(c)],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(
            MediaQuery.of(context).textScaler.scale(1) * app.textScale,
          ),
        ),
        child: Theme(
          data: AppTheme.forLang(Theme.of(context), context.lang),
          child: ColoredBox(
            color: Theme.of(context).colorScheme.surface,
            child: Center(
              child: ConstrainedBox(
                // Keeps phone-style layouts readable on tablets and iPad.
                constraints: const BoxConstraints(maxWidth: 720),
                child: child!,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
