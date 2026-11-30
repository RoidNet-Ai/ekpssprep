import 'dart:convert';

import 'package:ekpssprep/data/questions.dart';
import 'package:ekpssprep/features/study/study_data.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('readiness is 0 with no answers and grows with correct coverage', () {
    expect(readinessFrom({}).percent, 0);
    final mod = qMods.first;
    final size = questions.where((q) => q.mod == mod).length;
    final r = readinessFrom({mod: [size, size]});
    expect(r.byMod[mod], 100);
    expect(r.percent, 100 ~/ qMods.length);
    final half = readinessFrom({mod: [size, size ~/ 2]});
    expect(half.byMod[mod]! < 100, isTrue);
  });

  test('suggested goal stays in range', () {
    expect(suggestedGoal(0), 20);
    expect(suggestedGoal(1), 60);
    expect(suggestedGoal(10000), 5);
  });

  test('mock snapshot survives a restart and rejects unknown ids', () async {
    SharedPreferences.setMockInitialValues({});
    final ids = [for (final q in questions.take(30)) q.id];
    await saveMockSnapshot(MockSnapshot(
        ids: ids, index: 7, score: 5, deadlineMs: 123456, extra: 1));
    final s = (await loadMockSnapshot())!;
    expect(s.ids, ids);
    expect(s.index, 7);
    expect(s.score, 5);
    expect(s.deadlineMs, 123456);
    expect(s.extra, 1);
    await clearMockSnapshot();
    expect(await loadMockSnapshot(), isNull);
    SharedPreferences.setMockInitialValues({
      'ekMockSnap': jsonEncode({'ids': ['nope'], 'i': 0, 's': 0, 'd': 1, 'x': 0})
    });
    expect(await loadMockSnapshot(), isNull);
  });
}
