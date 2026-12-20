import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../data/missed.dart';
import 'app_store.dart' show prefsProvider;

/// True while the store screenshots are being rendered.
///
/// The capture walker answers questions to photograph the answered state, and
/// those taps must not land in the user's record. `!kReleaseMode` keeps the
/// flag out of a release build.
const bool captureMode = bool.fromEnvironment('CAPTURE_MODE') && !kReleaseMode;

/// The one owner of the user's answer record.
///
/// Progress used to be written by a free function that opened
/// `SharedPreferences` itself and named the two keys inline, so the practice
/// page and the mock page could each write the record their own way and
/// nothing could assert what it should hold. The record now has a single home:
/// this class names the keys, reads them and writes them, and every page goes
/// through it.
///
/// The stored shape is the one older builds wrote, unchanged: `ekStats` is a
/// JSON object of `mod -> [answered, correct]`, and `ekMissed` is the list of
/// question ids the user last answered wrong. A record written by a shipped
/// build therefore reads here exactly as it read there.
class ProgressStore {
  ProgressStore(this._prefs);

  final SharedPreferences _prefs;

  /// The two preference keys this app keeps progress under. Nothing outside
  /// this file may name them; `test/progress_owner_test.dart` fails the build
  /// if anything does.
  static const String missedKey = 'ekMissed';
  static const String statsKey = 'ekStats';

  /// Question ids the user last answered wrong, newest last.
  List<String> get missed => _prefs.getStringList(missedKey) ?? const [];

  /// `mod -> [answered, correct]`, decoded from the stored JSON.
  ///
  /// A module this build does not know is kept as it is, and a value that will
  /// not decode reads as no record at all rather than as a crash in a page.
  Map<String, dynamic> get stats {
    final raw = _prefs.getString(statsKey);
    if (raw == null) return {};
    try {
      final decoded = jsonDecode(raw);
      return decoded is Map<String, dynamic> ? decoded : {};
    } on FormatException {
      return {};
    }
  }

  /// Records one answer: the module tally always, and - when the question
  /// carries an id - the missed list. Nothing is written in capture mode.
  Future<void> recordAnswer(String mod, bool ok, {String? id}) async {
    if (captureMode) return;
    if (id != null) {
      await _prefs.setStringList(missedKey, updateMissed(missed, id, ok));
    }
    final m = stats;
    final cur = (m[mod] as List?) ?? const [0, 0];
    m[mod] = [
      (cur[0] as num).toInt() + 1,
      (cur[1] as num).toInt() + (ok ? 1 : 0),
    ];
    await _prefs.setString(statsKey, jsonEncode(m));
  }

  /// Forgets the module tallies. Everything else - the missed list, the mock
  /// best score - stays where it is.
  Future<void> clearStats() => _prefs.remove(statsKey);
}

/// Progress reads the same [SharedPreferences] the rest of the app does, so
/// there is one instance and one record behind every page.
final progressProvider = Provider<ProgressStore>(
  (ref) => ProgressStore(ref.watch(prefsProvider)),
);
