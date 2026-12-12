import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:go_router/go_router.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/config/app_config.dart';
import '../../core/l10n/strings.dart';
import '../../core/services/purchase_service.dart';
import '../../data/questions.dart';
import '../../core/theme/app_theme.dart';

/// Where the paywall was opened from. Only picks the headline.
enum PaywallSource { firstOpen, limit, locked, mock, settings, welcome }

/// Pro paywall: weekly / monthly / yearly / lifetime from RevenueCat
/// offerings, restore, terms/privacy links. When no SDK key is configured,
/// the page still explains Pro and never offers a broken purchase.
class PaywallPage extends StatefulWidget {
  const PaywallPage({
    super.key,
    this.source = PaywallSource.settings,
    this.previewOfferings,
  });
  final PaywallSource source;

  /// Test/review hook: render these offerings instead of loading from
  /// RevenueCat. Null in production.
  final Offerings? previewOfferings;

  @override
  State<PaywallPage> createState() => _PaywallPageState();
}

class _PaywallPageState extends State<PaywallPage> {
  Offerings? _offerings;
  bool _busy = false;
  /// True while the store call is in flight. The call itself is capped at 5s
  /// in PurchaseService.offerings(), so this can never spin forever.
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    if (widget.previewOfferings != null) {
      _offerings = widget.previewOfferings;
      _loading = false;
    } else {
      PurchaseService.offerings().then((o) {
        if (!mounted) return;
        setState(() {
          _offerings = o;
          _loading = false;
        });
      });
    }
  }

  /// Runs the store call again from the empty state, so a failed or slow
  /// offerings response is never a dead end.
  void _reload() {
    setState(() => _loading = true);
    PurchaseService.offerings().then((o) {
      if (!mounted) return;
      setState(() {
        _offerings = o;
        _loading = false;
      });
    });
  }

  List<Package> get _packages {
    final current = widget.source == PaywallSource.welcome
        ? _offerings?.all['welcome']
        : _offerings?.current;
    if (current == null) return [];
    final order = [
      PackageType.weekly,
      PackageType.monthly,
      PackageType.annual,
      PackageType.lifetime,
    ];
    final list = [...current.availablePackages];
    list.sort(
      (a, b) =>
          order.indexOf(a.packageType).compareTo(order.indexOf(b.packageType)),
    );
    return list;
  }

  String _labelFor(Package p) {
    final t = context.t;
    return switch (p.packageType) {
      PackageType.weekly => t('weekly'),
      PackageType.monthly => t('monthly'),
      PackageType.annual => t('yearly'),
      PackageType.lifetime => t('lifetime'),
      _ => p.storeProduct.title,
    };
  }

  Future<void> _buy(Package p) async {
    setState(() => _busy = true);
    final outcome = await PurchaseService.buy(p);
    if (!mounted) return;
    setState(() => _busy = false);
    final t = context.t;
    switch (outcome) {
      case PurchaseOutcome.success:
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(t('proThanks'))));
        context.pop();
      case PurchaseOutcome.cancelled:
        break;
      case PurchaseOutcome.failed:
      case PurchaseOutcome.unavailable:
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(t('purchaseFailed'))));
    }
  }

  /// Full price of the matching regular package, only when the welcome
  /// price is really lower. Both numbers come from the store.
  String? _compareAt(Package p) {
    if (widget.source != PaywallSource.welcome) return null;
    final current = _offerings?.current;
    if (current == null) return null;
    for (final r in current.availablePackages) {
      if (r.packageType == p.packageType &&
          r.storeProduct.price > p.storeProduct.price) {
        return r.storeProduct.priceString;
      }
    }
    return null;
  }

  /// Closing a paywall opens the one-time welcome offer once, only when the
  /// store actually has a welcome offering with packages.
  Future<void> _close() async {
    try {
      if (widget.source != PaywallSource.welcome &&
          !PurchaseService.proUnlocked) {
        final prefs = await SharedPreferences.getInstance();
        final already = prefs.getBool('pw_welcome_shown') ?? false;
        if (!already) {
          final w = _offerings?.all['welcome'];
          if (w != null && w.availablePackages.isNotEmpty) {
            await prefs.setBool('pw_welcome_shown', true);
            if (!mounted) return;
            context.pushReplacement('/paywall', extra: 'welcome');
            return;
          }
        }
      }
    } catch (e) {
      debugPrint('paywall close: $e');
    }
    // The close button must always work, whatever the offer logic did.
    if (mounted) context.pop();
  }

  Future<void> _restore() async {
    setState(() => _busy = true);
    final restored = await PurchaseService.restore();
    if (!mounted) return;
    setState(() => _busy = false);
    final t = context.t;
    if (restored == true) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(t('restoreDone'))));
      context.pop();
    } else {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(t('restoreNone'))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: IconButton(
                icon: const Icon(Icons.close),
                onPressed: _close,
              ),
            ),
            if (widget.source == PaywallSource.welcome)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Chip(
                  avatar: const Icon(Icons.local_offer_rounded, size: 18),
                  label: Text(t('pwWelcomeChip')),
                ),
              ),
            _Hero(source: widget.source),
            const SizedBox(height: 16),
            const _CompareCard(),
            const SizedBox(height: 24),
            if (_loading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 32),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_packages.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      Text(
                        t('pwPlansUnavailable'),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 4),
                      TextButton.icon(
                        onPressed: _reload,
                        icon: const Icon(Icons.refresh_rounded, size: 18),
                        label: Text(t('pwRetry')),
                      ),
                    ],
                  ),
                ),
              )
            else
              for (var i = 0; i < _packages.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _PackageTile(
                    package: _packages[i],
                    label: _labelFor(_packages[i]),
                    highlighted: _packages[i].packageType == PackageType.annual,
                    badge: t('bestValue'),
                    compareAt: _compareAt(_packages[i]),
                    renewal:
                        _packages[i].packageType != PackageType.lifetime
                            ? t('pwRenewal')
                            : null,
                    onTap: _busy ? null : () => _buy(_packages[i]),
                  ),
                ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: _busy ? null : _restore,
              child: Text(t('restore')),
            ),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 16,
              children: [
                InkWell(
                  onTap: () => launchUrl(
                    Uri.parse(AppConfig.termsOfUseUrl),
                    mode: LaunchMode.externalApplication,
                  ),
                  child: Text(
                    t('terms'),
                    style: TextStyle(color: scheme.primary, fontSize: 12),
                  ),
                ),
                InkWell(
                  onTap: () => launchUrl(
                    Uri.parse(AppConfig.privacyPolicyUrl),
                    mode: LaunchMode.externalApplication,
                  ),
                  child: Text(
                    t('privacy'),
                    style: TextStyle(color: scheme.primary, fontSize: 12),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _PackageTile extends StatelessWidget {
  const _PackageTile({
    required this.package,
    required this.label,
    required this.highlighted,
    required this.badge,
    this.compareAt,
    this.renewal,
    this.onTap,
  });

  final Package package;
  final String label;
  final bool highlighted;
  final String badge;
  final String? compareAt;
  final String? renewal;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: highlighted ? scheme.primaryContainer : scheme.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: highlighted ? scheme.primary : scheme.outlineVariant,
              width: highlighted ? 2 : 1,
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: Theme.of(context).textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    if (highlighted)
                      Text(
                        badge,
                        style: Theme.of(context).textTheme.labelSmall
                            ?.copyWith(color: scheme.primary),
                      ),
                    // Only a subscription carries a renewal sentence; the
                    // lifetime tile passes null here.
                    if (renewal != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          renewal!,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (compareAt != null)
                    Text(
                      compareAt!,
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          decoration: TextDecoration.lineThrough,
                          color: scheme.onSurfaceVariant),
                    ),
                  Text(
                    package.storeProduct.priceString,
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}


class _Hero extends StatelessWidget {
  const _Hero({required this.source});
  final PaywallSource source;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final (title, sub) = switch (source) {
      PaywallSource.limit || PaywallSource.locked => (
          t('pwLimitTitle'),
          t('pwLimitSub')
        ),
      PaywallSource.welcome => (t('pwWelcomeTitle'), t('pwWelcomeSub')),
      _ => (t('upgradeTitle'), t('upgradeSubtitle')),
    };
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.deep, AppColors.seed],
        ),
      ),
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.18),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.workspace_premium_rounded,
                size: 36, color: Color(0xFFFFC857)),
          ),
          const SizedBox(height: 14),
          Text(title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.w900)),
          const SizedBox(height: 6),
          Text(sub,
              textAlign: TextAlign.center,
              style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.9), fontSize: 14)),
        ],
      ),
    );
  }
}

/// Free vs Pro, so the user sees exactly what the paid plan changes.
class _CompareCard extends StatelessWidget {
  const _CompareCard();

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final scheme = Theme.of(context).colorScheme;
    final rows = <(IconData, String, String, String)>[
      (
        Icons.quiz_rounded,
        t('pwRowQ'),
        t('pwQFree'),
        t('pwQPro')
      ),
      (Icons.timer_rounded, t('pwRowMocks'), t('pwMFree'), t('pwMPro')),
      (Icons.block_rounded, t('pwRowAds'), t('pwAFree'), t('pwAPro')),
    ];
    return Column(
      children: [
        for (final r in rows)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              children: [
                Icon(Icons.check_circle_rounded, size: 22, color: scheme.primary),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        r.$2,
                        style: const TextStyle(
                            fontSize: 15.5, fontWeight: FontWeight.w600),
                      ),
                      Text(
                        '${t('pwColFree')}: ${r.$3} · ${t('pwColPro')}: ${r.$4}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
