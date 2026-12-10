import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../l10n/strings.dart';

final prefsProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError('override in main');
});

class AppState {
  const AppState({
    this.langCode = 'system',
    this.themeCode = 'system',
    this.textScale = 1.0,
    this.favorites = const {},
  });

  final String langCode; // 'system' or a supported code
  final String themeCode; // 'system' | 'light' | 'dark' | 'contrast'
  final double textScale; // 1.0, 1.3 or 1.6
  final Set<String> favorites;

  AppState copyWith({
    String? langCode,
    String? themeCode,
    double? textScale,
    Set<String>? favorites,
  }) => AppState(
    langCode: langCode ?? this.langCode,
    themeCode: themeCode ?? this.themeCode,
    textScale: textScale ?? this.textScale,
    favorites: favorites ?? this.favorites,
  );
}

final appProvider = NotifierProvider<AppStore, AppState>(AppStore.new);

class AppStore extends Notifier<AppState> {
  late SharedPreferences _prefs;

  /// Values the settings controls can show. A stored value outside these lists
  /// (an older build, a restored backup, a hand-edited fixture) would leave a
  /// dropdown with no selected label, so it is clamped on load, not in the widget.
  static const themeCodes = {'system', 'light', 'dark', 'contrast'};
  static const textScales = <double>[1.0, 1.3, 1.6];

  @override
  AppState build() {
    _prefs = ref.read(prefsProvider);
    final lang = _prefs.getString('langCode') ?? 'system';
    final theme = _prefs.getString('themeCode') ?? 'system';
    final scale = _prefs.getDouble('textScale') ?? 1.0;
    final cleanLang =
        (lang == 'system' || supportedLangCodes.contains(lang)) ? lang : 'system';
    final cleanTheme = themeCodes.contains(theme) ? theme : 'system';
    final cleanScale = textScales.contains(scale) ? scale : 1.0;
    if (cleanLang != lang || cleanTheme != theme || cleanScale != scale) {
      _prefs.setString('langCode', cleanLang);
      _prefs.setString('themeCode', cleanTheme);
      _prefs.setDouble('textScale', cleanScale);
    }
    return AppState(
      langCode: cleanLang,
      themeCode: cleanTheme,
      textScale: cleanScale,
      favorites: (_prefs.getStringList('favorites') ?? []).toSet(),
    );
  }

  Future<void> setLang(String code) async {
    await _prefs.setString('langCode', code);
    state = state.copyWith(langCode: code);
  }

  Future<void> setTheme(String code) async {
    await _prefs.setString('themeCode', code);
    state = state.copyWith(themeCode: code);
  }

  Future<void> setTextScale(double v) async {
    await _prefs.setDouble('textScale', v);
    state = state.copyWith(textScale: v);
  }

  Future<bool> toggleFavorite(String id) async {
    final favs = {...state.favorites};
    final added = favs.add(id);
    if (!added) favs.remove(id);
    await _prefs.setStringList('favorites', favs.toList());
    state = state.copyWith(favorites: favs);
    return added;
  }
}
