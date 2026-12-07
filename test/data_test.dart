import 'package:flutter_test/flutter_test.dart';
import 'package:ekpssprep/core/l10n/strings.dart';
import 'package:ekpssprep/data/questions.dart';

void main() {
  test('question bank is valid', () {
    expect(questions.length, 1052);
    final ids = questions.map((q) => q.id).toSet();
    expect(ids.length, questions.length);
    for (final q in questions) {
      expect(qMods.contains(q.mod), isTrue, reason: q.id);
      expect(q.choicesEn.length, 4, reason: q.id);
      expect(q.choicesAr.length, 4, reason: q.id);
      expect(q.correct, inInclusiveRange(0, 3), reason: q.id);
      expect(q.qEn, isNotEmpty, reason: q.id);
      expect(q.qAr, isNotEmpty, reason: q.id);
      expect(q.expEn, isNotEmpty, reason: q.id);
      expect(q.expAr, isNotEmpty, reason: q.id);
    }
    for (final m in qMods) {
      expect(questions.where((q) => q.mod == m).length,
          greaterThanOrEqualTo(8),
          reason: m);
    }
  });

  test('correct answer is rarely the longest option', () {
    // Guards against longest-answer bias: a test-taker must not be able to
    // score by always picking the longest choice.
    var longest = 0;
    for (final q in questions) {
      final lens = q.choicesEn.map((c) => c.length).toList();
      final maxLen = lens.reduce((a, b) => a > b ? a : b);
      if (lens.where((l) => l == maxLen).length == 1 &&
          lens[q.correct] == maxLen) {
        longest++;
      }
    }
    expect(longest / questions.length, lessThanOrEqualTo(0.45),
        reason: '$longest of ${questions.length} correct answers are the longest option');
  });

  test('correct answers spread across all four slots', () {
    // Guards the fixed option-A flaw: practice and mock pages display choices
    // in shuffledOrder(q), so the correct slot must vary across questions.
    final tally = [0, 0, 0, 0];
    for (final q in questions) {
      tally[shuffledOrder(q).indexOf(q.correct)]++;
    }
    for (var slot = 0; slot < 4; slot++) {
      expect(tally[slot], greaterThanOrEqualTo(questions.length ~/ 8),
          reason: 'slot $slot gets ${tally[slot]} of ${questions.length}');
    }
    // No stored bank may put every correct answer in one slot.
    final stored = [0, 0, 0, 0];
    for (final q in questions) {
      stored[q.correct]++;
    }
    expect(stored.where((n) => n > 0).length, greaterThan(1));
  });

  test('glossary is bilingual', () {
    expect(glossary.length, greaterThanOrEqualTo(30));
    for (final g in glossary) {
      expect(g.termEn, isNotEmpty);
      expect(g.termAr, isNotEmpty);
      expect(g.defEn, isNotEmpty);
      expect(g.defAr, isNotEmpty);
    }
  });

  test('string maps have identical keys', () {
    expect(enStrings.keys.toSet(), arStrings.keys.toSet());
    expect(enStrings.keys.toSet(), trStrings.keys.toSet());
  });
}
