import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

/// WCAG contrast ratio between two colors (1..21).
double ratio(Color a, Color b) {
  double lum(Color c) {
    double ch(double v) =>
        v <= 0.04045 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
    return 0.2126 * ch(c.r) + 0.7152 * ch(c.g) + 0.0722 * ch(c.b);
  }

  final l1 = lum(a);
  final l2 = lum(b);
  final hi = l1 > l2 ? l1 : l2;
  final lo = l1 > l2 ? l2 : l1;
  return (hi + 0.05) / (lo + 0.05);
}

void main() {
  const ink = Color(0xFF1B1B1B);
  test('answered option ink on pale correct/wrong fills beats 4.5:1', () {
    expect(ratio(ink, Colors.green.shade100), greaterThanOrEqualTo(4.5));
    expect(ratio(ink, Colors.red.shade100), greaterThanOrEqualTo(4.5));
  });
}
