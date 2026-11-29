import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// No ad-free claims in any user-facing text: strings, store listings,
/// fastlane metadata and the README. Ads are described neutrally and Pro as
/// supporting ongoing development.
void main() {
  final claim = RegExp(
      r'remove ads|remove the ads|ad-free|ad free|adfree|without ads|no ads|'
      r'turns? off (the )?ads|removes? (all |the )?ads|hide (the )?(ad|banner)|'
      r'إزالة الإعلانات|بدون إعلانات|بلا إعلانات|توقف الإعلانات|يزيل الإعلانات|'
      r'دون إعلانات|reklams[ıi]z|reklamlar[ıi] kald[ıi]r|sin anuncios|'
      r'quitar anuncios|विज्ञापन[- ]मुक्त|विज्ञापन हट|tanpa iklan|hapus iklan|'
      r'buang iklan|sans publicit|supprimer les publicit|বিজ্ঞাপন সরান|'
      r'বিজ্ঞাপনমুক্ত|اشتہارات ہٹا|اشتہارات کے بغیر',
      caseSensitive: false);

  test('no ad-free claims in user-facing text', () {
    final files = <File>[];
    for (final dir in ['lib/core/l10n', 'store', 'fastlane/metadata']) {
      final d = Directory(dir);
      if (!d.existsSync()) continue;
      files.addAll(d
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => RegExp(r'\.(dart|md|txt)$').hasMatch(f.path)));
    }
    final readme = File('README.md');
    if (readme.existsSync()) files.add(readme);
    expect(files, isNotEmpty);
    for (final f in files) {
      final m = claim.firstMatch(f.readAsStringSync());
      expect(m, isNull, reason: '${f.path} contains "${m?.group(0)}"');
    }
  });
}
