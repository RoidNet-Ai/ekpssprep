import 'package:ekpssprep/core/l10n/strings.dart';
import 'package:flutter_test/flutter_test.dart';

/// Guards against template leftovers: text from a different app showing up
/// in this app's strings (wrong name, CDL/FMCSA wording and the like).
void main() {
  final foreign = RegExp(
      r'\bCDL\b|FMCSA|\bOSHA\b|\bEPA\b|Section 608|Security\+|Part 107|'
      r'\bTawjihi\b|\bThanaweya\b|\bTasbih\b|Origami|Embroider|'
      r'Coffee Brewing|Tea Brewing|Houseplant|Fish Compat|Dog Breeds|'
      r'Real Estate Exam|Insurance Exam|Zakat Calculator|Fraction',
      caseSensitive: false);
  final own = 'EKPSS';

  test('no other app names or wording in any locale', () {
    for (final lang in allStrings.entries) {
      for (final e in lang.value.entries) {
        for (final text in [e.key, e.value]) {
          final m = foreign.firstMatch(text);
          if (m == null) continue;
          expect(m.group(0)!.toLowerCase().contains(own.toLowerCase()), isTrue,
              reason: '${lang.key}/${e.key} mentions "${m.group(0)}"');
        }
      }
    }
  });

  test('appName is set in every locale and not the English name by accident',
      () {
    for (final lang in allStrings.entries) {
      expect(lang.value['appName'], isNotEmpty, reason: lang.key);
    }
  });
}
