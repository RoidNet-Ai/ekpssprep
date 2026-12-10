// The completeness guard, shared from roidnet_qa_guards: every locale carries
// every key the source language has. Turkish is the source language here.
import 'package:flutter_test/flutter_test.dart';
import 'package:roidnet_qa_guards/string_table.dart';

import 'package:ekpssprep/core/l10n/strings.dart';

void main() {
  test('every locale carries every Turkish key', () {
    final missing = missingKeysByLocale(allStrings, reference: 'tr');
    expect(missing, isEmpty, reason: describeGaps(missing));
  });

  test('no locale holds a blank value', () {
    final blank = blankValuesByLocale(allStrings);
    expect(blank, isEmpty, reason: describeGaps(blank));
  });
}
