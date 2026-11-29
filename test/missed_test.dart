import 'package:flutter_test/flutter_test.dart';
import 'package:ekpssprep/data/missed.dart';

void main() {
  test('wrong answers are added once, right answers clear them', () {
    var m = <String>[];
    m = updateMissed(m, 'q1', false);
    m = updateMissed(m, 'q2', false);
    m = updateMissed(m, 'q1', false);
    expect(m, ['q2', 'q1']);
    m = updateMissed(m, 'q2', true);
    expect(m, ['q1']);
    expect(updateMissed(m, 'q9', true), ['q1']);
  });
}
