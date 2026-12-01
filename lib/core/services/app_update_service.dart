import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../config/app_config.dart';
import '../l10n/strings.dart';
import 'firebase_service.dart';

/// Remote-controlled app update check (Firestore `config/app_control`).
/// Supports optional and force updates, resolved in this order:
/// package-keyed map, platform map, document root fields.
/// Call from HomeScreen's post-frame callback, never on Splash.
class AppUpdateService {
  AppUpdateService._();
  static final AppUpdateService instance = AppUpdateService._();
  bool _checked = false;

  Future<void> checkForUpdates(BuildContext context) async {
    if (_checked || !AppConfig.firebaseEnabled || !FirebaseService.ready) {
      return;
    }
    _checked = true;
    try {
      final doc = await FirebaseFirestore.instance
          .collection(AppConfig.configCollection)
          .doc(AppConfig.appControlDoc)
          .get();
      if (!doc.exists) return;
      final data = doc.data()!;
      final pkgKey = AppConfig.packageName.replaceAll('.', '_');
      Map<String, dynamic> level = data;
      for (final key in [
        pkgKey,
        AppConfig.packageName,
        AppConfig.packageSuffix,
        Platform.isAndroid ? 'android' : 'ios',
      ]) {
        final v = data[key];
        if (v is Map<String, dynamic>) level = {...data, ...v};
      }
      final info = await PackageInfo.fromPlatform();
      final latest = (level['latest_version'] ?? '') as String;
      final min = (level['min_version'] ?? '') as String;
      final force = level['force_update'] == true;
      final current = info.version;
      bool newer(String a, String b) {
        final pa = a.split('.').map((e) => int.tryParse(e) ?? 0).toList();
        final pb = b.split('.').map((e) => int.tryParse(e) ?? 0).toList();
        for (var i = 0; i < 3; i++) {
          final x = i < pa.length ? pa[i] : 0;
          final y = i < pb.length ? pb[i] : 0;
          if (x != y) return x > y;
        }
        return false;
      }

      final needsForce = force && min.isNotEmpty && newer(min, current);
      final needsOptional = latest.isNotEmpty && newer(latest, current);
      if ((!needsForce && !needsOptional) || !context.mounted) return;
      final url =
          (level[Platform.isAndroid ? 'store_url_android' : 'store_url_ios'] ??
                  level['store_url'] ??
                  (Platform.isAndroid
                      ? AppConfig.playStoreUrl
                      : AppConfig.appStoreUrl))
              as String;
      final isAr = context.isAr;
      final title =
          (isAr
                  ? level['update_title_ar'] ?? level['update_title_en']
                  : level['update_title_en'] ?? level['update_title_ar'])
              as String? ??
          (isAr ? 'تحديث متوفر' : 'Update available');
      final msg =
          (isAr
                  ? level['update_msg_ar'] ?? level['update_msg_en']
                  : level['update_msg_en'] ?? level['update_msg_ar'])
              as String? ??
          (isAr
              ? 'يتوفر إصدار أحدث من التطبيق.'
              : 'A newer version of the app is available.');
      await showDialog<void>(
        context: context,
        barrierDismissible: !needsForce,
        builder: (c) => PopScope(
          canPop: !needsForce,
          child: AlertDialog(
            title: Text(title),
            content: Text(msg),
            actions: [
              if (!needsForce)
                TextButton(
                  onPressed: () => Navigator.of(c).pop(),
                  child: Text(isAr ? 'لاحقاً' : 'Later'),
                ),
              FilledButton(
                onPressed: () => launchUrl(
                  Uri.parse(url),
                  mode: LaunchMode.externalApplication,
                ),
                child: Text(isAr ? 'تحديث' : 'Update'),
              ),
            ],
          ),
        ),
      );
    } catch (_) {
      // Update checks must never break the app.
    }
  }
}
