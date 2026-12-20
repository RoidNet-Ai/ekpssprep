// Progress has one owner: lib/core/store/progress_store.dart.
//
// It used to have none. `recordAnswer` was a free function in the practice page
// that opened SharedPreferences itself and named `ekMissed` and `ekStats`
// inline, so the practice page and the mock page each wrote the record their
// own way and nothing asserted what it held. The store fixed that; these tests
// are what keeps it fixed - the second group fails the build if a page names
// the keys or writes them itself again.
import 'dart:io';

import 'package:ekpssprep/core/store/progress_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _owner = 'lib/core/store/progress_store.dart';

/// Comments are not code: a doc comment that explains what a key holds must not
/// turn the guard red, and an offender cannot hide a write in one.
String _stripComments(String s) {
  final noBlock = s.replaceAll(RegExp(r'/\*[\s\S]*?\*/'), '');
  return noBlock
      .split('\n')
      .map((l) {
        final i = l.indexOf('//');
        return i >= 0 ? l.substring(0, i) : l;
      })
      .join('\n');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<ProgressStore> storeOn(Map<String, Object> seed) async {
    SharedPreferences.setMockInitialValues(seed);
    return ProgressStore(await SharedPreferences.getInstance());
  }

  group('the store is the record', () {
    test('an answer counts in the module tally and the missed list', () async {
      final store = await storeOn({});
      await store.recordAnswer('turkce', false, id: 'q1');
      expect(store.stats['turkce'], [1, 0]);
      expect(store.missed, ['q1']);
      await store.recordAnswer('turkce', true, id: 'q1');
      expect(store.stats['turkce'], [2, 1]);
      expect(store.missed, isEmpty,
          reason: 'getting it right takes it off the review list');
    });

    test('an answer with no question id still counts in the tally', () async {
      final store = await storeOn({});
      await store.recordAnswer('mat', true);
      expect(store.stats['mat'], [1, 1]);
      expect(store.missed, isEmpty);
    });

    test('the store writes the shape the shipped build wrote', () async {
      final store = await storeOn({});
      await store.recordAnswer('turkce', false, id: 'q1');
      final prefs = await SharedPreferences.getInstance();
      // Two keys, the same names, the same shapes: a list of ids, and a JSON
      // object of two-int lists. This is what makes an existing record readable.
      expect(prefs.getStringList(ProgressStore.missedKey), ['q1']);
      expect(prefs.getString(ProgressStore.statsKey), '{"turkce":[1,0]}');
    });

    test('a record written by the shipped build still reads the same', () async {
      final store = await storeOn({
        'ekStats':
            '{"turkce":[10,8],"mat":[9,6],"tarih":[12,10],"yurt":[6,5],"cog":[5,3]}',
        'ekMissed': ['q7', 'q9'],
      });
      expect(store.stats, {
        'turkce': [10, 8],
        'mat': [9, 6],
        'tarih': [12, 10],
        'yurt': [6, 5],
        'cog': [5, 3],
      });
      expect(store.missed, ['q7', 'q9']);
    });

    test('a module this build does not know survives an answer', () async {
      final store = await storeOn({
        'ekStats': '{"turkce":[10,8],"legacy":[3,2]}',
      });
      await store.recordAnswer('turkce', true, id: 'q1');
      expect(store.stats['turkce'], [11, 9]);
      expect(store.stats['legacy'], [3, 2],
          reason: 'an older record is read and rewritten, never trimmed');
    });

    test('a value that will not decode reads as no record, then takes one',
        () async {
      final store = await storeOn({'ekStats': 'not json'});
      expect(store.stats, isEmpty);
      await store.recordAnswer('turkce', true, id: 'q1');
      expect(store.stats['turkce'], [1, 1]);
    });

    test('clearing the tallies leaves the missed list and the mock best alone',
        () async {
      final store = await storeOn({
        'ekStats': '{"turkce":[4,3]}',
        'ekMissed': ['q1'],
        'ekMockBest': 7,
      });
      await store.clearStats();
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(ProgressStore.statsKey), isNull);
      expect(prefs.getStringList(ProgressStore.missedKey), ['q1']);
      expect(prefs.getInt('ekMockBest'), 7);
      expect(store.stats, isEmpty);
    });
  });

  group('no page writes the record itself', () {
    test('the two keys are named in the owner and nowhere else', () {
      final offenders = <String>[];
      for (final f
          in Directory('lib').listSync(recursive: true).whereType<File>()) {
        if (!f.path.endsWith('.dart')) continue;
        final rel = f.path.replaceAll(r'\', '/');
        if (rel == _owner) continue;
        final code = _stripComments(f.readAsStringSync());
        for (final key in [ProgressStore.missedKey, ProgressStore.statsKey]) {
          if (code.contains("'$key'") || code.contains('"$key"')) {
            offenders.add('$rel names $key itself');
          }
        }
        for (final name in ['missedKey', 'statsKey']) {
          if (code.contains('ProgressStore.$name')) {
            offenders.add('$rel reaches for ProgressStore.$name');
          }
        }
      }
      expect(
        offenders,
        isEmpty,
        reason: 'progress is written by ProgressStore and by nothing else. A '
            'page that wants to record or read an answer asks '
            'ref.read(progressProvider) instead of naming a key, so the record '
            'has one shape and one place to assert it: $offenders',
      );
    });

    test('both pages that record an answer go through the store', () {
      for (final page in [
        'lib/features/practice/question_page.dart',
        'lib/features/mock/mock_page.dart',
      ]) {
        final code = _stripComments(File(page).readAsStringSync());
        expect(code, contains('read(progressProvider)'),
            reason: '$page must record its answer through ProgressStore');
      }
    });

    test('the store is handed the app\'s SharedPreferences, never its own', () {
      final code = _stripComments(File(_owner).readAsStringSync());
      expect(code, isNot(contains('SharedPreferences.getInstance')),
          reason: 'a store that opens its own instance can drift from the one '
              'prefsProvider holds, which is how two owners come back');
      expect(code, contains('progressProvider'));
    });
  });
}
