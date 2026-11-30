import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../data/questions.dart';

/// Study-progress estimate. It is a study estimate only and does not
/// predict any real exam result.
class Readiness {
  const Readiness(this.percent, this.byMod);
  final int percent;
  final Map<String, int> byMod;

  String? get weakest {
    if (byMod.isEmpty) return null;
    final l = byMod.entries.toList()..sort((a, b) => a.value.compareTo(b.value));
    return l.first.key;
  }
}

/// [stats] is the decoded 'ekStats' map: mod -> [answered, correct].
/// Per subject: accuracy, weighted by how much of the bank was attempted
/// (capped at 1). Averaged over subjects.
Readiness readinessFrom(Map<String, dynamic> stats) {
  final out = <String, int>{};
  for (final m in qMods) {
    final size = questions.where((q) => q.mod == m).length;
    if (size == 0) continue;
    final cur = (stats[m] as List?) ?? const [0, 0];
    final a = (cur[0] as num).toInt();
    final c = (cur[1] as num).toInt();
    if (a == 0) {
      out[m] = 0;
      continue;
    }
    final cover = (a / size).clamp(0.0, 1.0);
    out[m] = (100 * (c / a) * cover).round();
  }
  if (out.isEmpty) return const Readiness(0, {});
  final avg = out.values.reduce((a, b) => a + b) / out.length;
  return Readiness(avg.round(), out);
}

Future<Readiness> loadReadiness() async {
  final p = await SharedPreferences.getInstance();
  final raw = p.getString('ekStats');
  Map<String, dynamic> m = {};
  if (raw != null) {
    try {
      m = jsonDecode(raw) as Map<String, dynamic>;
    } catch (_) {}
  }
  return readinessFrom(m);
}

/// Suggested daily question goal from the bank size and days left.
int suggestedGoal(int daysLeft) {
  if (daysLeft <= 0) return 20;
  final g = (questions.length / daysLeft).ceil();
  return g.clamp(5, 60);
}

/// An interrupted timed mock, so a killed app continues where it stopped.
class MockSnapshot {
  const MockSnapshot(
      {required this.ids,
      required this.index,
      required this.score,
      required this.deadlineMs,
      required this.extra});
  final List<String> ids;
  final int index;
  final int score;
  final int deadlineMs;
  final int extra;

  Map<String, dynamic> toJson() => {
        'ids': ids,
        'i': index,
        's': score,
        'd': deadlineMs,
        'x': extra,
      };

  static MockSnapshot? fromJson(Map<String, dynamic> j) {
    try {
      final ids = (j['ids'] as List).cast<String>();
      final known = {for (final q in questions) q.id};
      if (ids.isEmpty || !ids.every(known.contains)) return null;
      return MockSnapshot(
        ids: ids,
        index: (j['i'] as num).toInt(),
        score: (j['s'] as num).toInt(),
        deadlineMs: (j['d'] as num).toInt(),
        extra: (j['x'] as num).toInt(),
      );
    } catch (_) {
      return null;
    }
  }
}

const _mockKey = 'ekMockSnap';

Future<MockSnapshot?> loadMockSnapshot() async {
  final p = await SharedPreferences.getInstance();
  final raw = p.getString(_mockKey);
  if (raw == null) return null;
  try {
    return MockSnapshot.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  } catch (_) {
    return null;
  }
}

Future<void> saveMockSnapshot(MockSnapshot s) async {
  final p = await SharedPreferences.getInstance();
  await p.setString(_mockKey, jsonEncode(s.toJson()));
}

Future<void> clearMockSnapshot() async {
  final p = await SharedPreferences.getInstance();
  await p.remove(_mockKey);
}
