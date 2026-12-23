import 'package:material_ui/material_ui.dart';

/// Per-app palette (set by the stamping script from the opportunity pack).
class AppColors {
  static const Color seed = Color(0xFF1A3A6B);
  static const Color accent = Color(0xFFFFC933);
  static const Color deep = Color(0xFF0B1F3A);
  static const Color highlight = Color(0xFFEAF1FB);
}

class AppTheme {
  static ThemeData build(Brightness brightness) {
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.seed,
      secondary: AppColors.accent,
      brightness: brightness,
    );
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      brightness: brightness,
    );
    return base.copyWith(
      scaffoldBackgroundColor: brightness == Brightness.light
          ? const Color(0xFFF2F5FB)
          : null,
      cardTheme: CardThemeData(
        clipBehavior: Clip.antiAlias,
        elevation: 0,
        color: brightness == Brightness.light
            ? Colors.white
            : scheme.surfaceContainerHigh,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.5)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        isDense: true,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        ),
      ),
    );
  }

  /// High-contrast theme: black background, white text, yellow accents and
  /// heavy outlines, for low-vision users.
  static ThemeData contrast() {
    const yellow = Color(0xFFFFE600);
    final scheme = const ColorScheme.dark(
      primary: yellow,
      onPrimary: Colors.black,
      secondary: yellow,
      onSecondary: Colors.black,
      surface: Colors.black,
      onSurface: Colors.white,
      error: Color(0xFFFF8A80),
      outline: Colors.white,
    );
    final base = build(Brightness.dark);
    return base.copyWith(
      colorScheme: scheme,
      scaffoldBackgroundColor: Colors.black,
      cardTheme: CardThemeData(
        color: Colors.black,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: Colors.white, width: 2),
        ),
      ),
      navigationBarTheme: const NavigationBarThemeData(
        backgroundColor: Colors.black,
        indicatorColor: yellow,
      ),
    );
  }

  /// Applies the Arabic font family when the active language is Arabic.
  static ThemeData forLang(ThemeData base, String lang) {
    final themed = lang == 'ar'
        ? base.copyWith(textTheme: base.textTheme.apply(fontFamily: 'Almarai'))
        : base;
    // AppGlyphs carries the maths and superscript characters the question banks
    // use and the text faces do not: a fallback, so nothing else changes.
    return themed.copyWith(
      textTheme: themed.textTheme.apply(fontFamilyFallback: const ['AppGlyphs']),
    );
  }
}
