import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/config/app_config.dart';
import '../../core/l10n/strings.dart';
import '../../core/services/purchase_service.dart';
import '../../core/theme/app_theme.dart';

/// Pro paywall: weekly / monthly / yearly / lifetime from RevenueCat
/// offerings, restore, terms/privacy links. When no SDK key is configured,
/// the page still explains Pro and never offers a broken purchase.
class PaywallPage extends StatefulWidget {
  const PaywallPage({super.key, this.welcome = false});
  final bool welcome;

  @override
  State<PaywallPage> createState() => _PaywallPageState();
}

class _PaywallPageState extends State<PaywallPage> {
  Offerings? _offerings;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    PurchaseService.offerings().then((o) {
      if (mounted) setState(() => _offerings = o);
    });
  }

  List<Package> get _packages {
    final current = _offerings?.current;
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
                onPressed: () => context.pop(),
              ),
            ),
            Icon(
              Icons.workspace_premium_rounded,
              size: 72,
              color: AppColors.highlight,
            ),
            const SizedBox(height: 12),
            Text(
              t('upgradeTitle'),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineSmall
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            Text(
              t('upgradeSubtitle'),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 24),
            if (_packages.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    t('upgradeSubtitle'),
                    textAlign: TextAlign.center,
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
                    onTap: _busy ? null : () => _buy(_packages[i]),
                  ),
                ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: _busy ? null : _restore,
              child: Text(t('restore')),
            ),
            const SizedBox(height: 8),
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
    this.onTap,
  });

  final Package package;
  final String label;
  final bool highlighted;
  final String badge;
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
                  ],
                ),
              ),
              Text(
                package.storeProduct.priceString,
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
