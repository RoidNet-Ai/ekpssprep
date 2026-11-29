import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/config/app_config.dart';
import '../../core/l10n/strings.dart';
import '../../core/services/feedback_service.dart';
import '../../core/store/app_store.dart';

/// Unified RoidNet settings: language, theme, rate, feedback, share,
/// portfolio, privacy/terms, developer card with version.
class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  Future<void> _launch(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final app = ref.watch(appProvider);
    final t = context.t;
    return Scaffold(
      appBar: AppBar(title: Text(t('settingsTitle'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.language),
                  title: Text(t('language')),
                  trailing: DropdownButton<String>(
                    value: app.langCode,
                    underline: const SizedBox.shrink(),
                    items: [
                      DropdownMenuItem(
                          value: 'system', child: Text(t('themeSystem'))),
                      for (final c in supportedLangCodes)
                        DropdownMenuItem(
                            value: c, child: Text(langNativeNames[c]!)),
                    ],
                    onChanged: (v) =>
                        ref.read(appProvider.notifier).setLang(v ?? 'system'),
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.brightness_6_outlined),
                  title: Text(t('theme')),
                  trailing: DropdownButton<String>(
                    value: app.themeCode,
                    underline: const SizedBox.shrink(),
                    items: [
                      DropdownMenuItem(
                          value: 'system', child: Text(t('themeSystem'))),
                      DropdownMenuItem(
                          value: 'light', child: Text(t('themeLight'))),
                      DropdownMenuItem(
                          value: 'dark', child: Text(t('themeDark'))),
                      DropdownMenuItem(
                          value: 'contrast', child: Text(t('themeContrast'))),
                    ],
                    onChanged: (v) =>
                        ref.read(appProvider.notifier).setTheme(v ?? 'system'),
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.text_fields),
                  title: Text(t('textSize')),
                  trailing: DropdownButton<double>(
                    value: app.textScale,
                    underline: const SizedBox.shrink(),
                    items: [
                      DropdownMenuItem(
                          value: 1.0, child: Text(t('textSizeNormal'))),
                      DropdownMenuItem(
                          value: 1.3, child: Text(t('textSizeLarge'))),
                      DropdownMenuItem(
                          value: 1.6, child: Text(t('textSizeXL'))),
                    ],
                    onChanged: (v) =>
                        ref.read(appProvider.notifier).setTextScale(v ?? 1.0),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.workspace_premium_outlined),
                  title: Text(t('upgrade')),
                  subtitle: Text(t('upgradeSubtitle')),
                  onTap: () => context.push('/paywall'),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.star_rate_rounded),
                  title: Text(t('rateApp')),
                  onTap: () async {
                    final r = InAppReview.instance;
                    if (await r.isAvailable()) {
                      await r.requestReview();
                    } else {
                      await _launch(AppConfig.playStoreUrl);
                    }
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.chat_bubble_outline),
                  title: Text(t('feedback')),
                  onTap: () => _showFeedback(context),
                ),
                const Divider(height: 1),
                Builder(
                  builder: (tileContext) => ListTile(
                    leading: const Icon(Icons.ios_share),
                    title: Text(t('shareApp')),
                    onTap: () {
                      final box = tileContext.findRenderObject() as RenderBox?;
                      SharePlus.instance.share(ShareParams(
                        text: t('shareText', {'url': AppConfig.playStoreUrl}),
                        subject: t('shareSubject'),
                        sharePositionOrigin: box != null
                            ? box.localToGlobal(Offset.zero) & box.size
                            : null,
                      ));
                    },
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.apps_rounded),
                  title: Text(t('ourApps')),
                  onTap: () => _launch(AppConfig.ourAppsUrl),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.privacy_tip_outlined),
                  title: Text(t('privacy')),
                  onTap: () => _launch(AppConfig.privacyPolicyUrl),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.description_outlined),
                  title: Text(t('terms')),
                  onTap: () => _launch(AppConfig.termsOfUseUrl),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(AppConfig.developerName,
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  Text(AppConfig.supportEmail),
                  const SizedBox(height: 8),
                  FutureBuilder<PackageInfo>(
                    future: PackageInfo.fromPlatform(),
                    builder: (c, s) => Text(
                        '${t('version')}: ${s.data?.version ?? '1.0.0'}'),
                  ),
                  const SizedBox(height: 8),
                  Text(t('aboutAds'),
                      style: Theme.of(context).textTheme.bodySmall),
                  Text(t('aboutData'),
                      style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showFeedback(BuildContext context) {
    final message = TextEditingController();
    final email = TextEditingController();
    showDialog<void>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(c.t('feedback')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: email,
              decoration: InputDecoration(hintText: c.t('feedbackEmailHint')),
              keyboardType: TextInputType.emailAddress,
            ),
            const SizedBox(height: 8),
            TextField(
              controller: message,
              decoration: InputDecoration(hintText: c.t('feedbackHint')),
              maxLines: 4,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(c).pop(),
            child: Text(c.t('maybeLater')),
          ),
          FilledButton(
            onPressed: () async {
              final text = message.text.trim();
              if (text.isEmpty) return;
              Navigator.of(c).pop();
              await FeedbackService.send(
                  message: text, email: email.text.trim(), language: Localizations.localeOf(context).languageCode);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(context.t('feedbackThanks'))));
              }
            },
            child: Text(c.t('send')),
          ),
        ],
      ),
    );
  }
}
