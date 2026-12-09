import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/l10n/strings.dart';
import '../../core/services/purchase_service.dart';
import '../../core/theme/app_theme.dart';
import '../../widgets/back_scope.dart';

class _IntroPage {
  const _IntroPage(this.icon, this.title, this.body);
  final IconData icon;
  final String title;
  final String body;
}

/// First launch: three short intro pages, then the Pro paywall as the last
/// step. If the paywall is closed, a one-time welcome offer follows when the
/// store has one (the paywall page handles that).
class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key});

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  final _controller = PageController();
  int _page = 0;
  bool _busy = false;

  Future<void> _next() async {
    if (_busy) return;
    if (_page < 2) {
      await _controller.nextPage(
          duration: const Duration(milliseconds: 280), curve: Curves.easeOut);
      return;
    }
    setState(() => _busy = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('onboarded', true);
    } catch (e) {
      debugPrint('onboarding flag: $e');
    }
    if (!mounted) return;
    // Leave onboarding for good BEFORE anything else happens. Nothing below
    // can strand the user here: the paywall is pushed on top of home and its
    // result is never awaited. That await was the real dead end - closing the
    // paywall opens the one-time welcome offer with pushReplacement, which
    // replaces the route whose future we were waiting on, so the future never
    // completed, the busy flag was never cleared and the Start button stayed
    // disabled forever.
    setState(() => _busy = false);
    context.go('/home');
    Offerings? plans;
    try {
      plans = await PurchaseService.offerings();
    } catch (e) {
      debugPrint('onboarding offerings: $e');
    }
    if (!mounted) return;
    if (plans != null && plans.current != null) {
      context.push('/paywall', extra: 'firstOpen');
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final scheme = Theme.of(context).colorScheme;
    final pages = <_IntroPage>[
      _IntroPage(Icons.school_rounded, t('ob1Title'), t('ob1Body')),
      _IntroPage(Icons.menu_book_rounded, t('ob2Title'), t('ob2Body')),
      _IntroPage(Icons.timer_rounded, t('ob3Title'), t('ob3Body')),
    ];
    final last = _page == pages.length - 1;
    return BackScope(
      message: t('pressBackAgain'),
      onBack: () {
        if (_page == 0) return false;
        _controller.previousPage(
            duration: const Duration(milliseconds: 280), curve: Curves.easeOut);
        return true;
      },
      child: Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: PageView.builder(
                controller: _controller,
                itemCount: pages.length,
                onPageChanged: (i) => setState(() => _page = i),
                itemBuilder: (_, i) {
                  final p = pages[i];
                  return Padding(
                    padding: const EdgeInsets.fromLTRB(24, 32, 24, 8),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 160,
                          height: 160,
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [AppColors.seed, AppColors.deep],
                            ),
                          ),
                          child: Icon(p.icon, size: 80, color: Colors.white),
                        ),
                        const SizedBox(height: 36),
                        Text(
                          p.title,
                          textAlign: TextAlign.center,
                          style: Theme.of(context)
                              .textTheme
                              .headlineSmall
                              ?.copyWith(fontWeight: FontWeight.w900),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          p.body,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodyLarge,
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < pages.length; i++)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    width: i == _page ? 22 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: i == _page
                          ? scheme.primary
                          : scheme.outlineVariant,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
              child: FilledButton(
                onPressed: _busy ? null : _next,
                style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(54)),
                child: Text(last ? t('obStart') : t('obNext')),
              ),
            ),
          ],
        ),
      ),
    ),
    );
  }
}
