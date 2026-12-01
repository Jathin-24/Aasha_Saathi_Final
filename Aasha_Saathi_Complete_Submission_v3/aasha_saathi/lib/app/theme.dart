import 'package:flutter/material.dart';

/// Warm cream, forest green and muted gold; red is reserved for emergencies.
class AppColors {
  static const cream = Color(0xFFFBF6EC);
  static const forest = Color(0xFF1F4D3A);
  static const navy = Color(0xFF17283D);
  static const gold = Color(0xFFD9A441);
  static const emergency = Color(0xFFB3261E);
}

ThemeData buildTheme({required Brightness brightness, required bool highContrast}) {
  final dark = brightness == Brightness.dark;
  var scheme = ColorScheme.fromSeed(seedColor: AppColors.forest, brightness: brightness).copyWith(
    primary: dark ? const Color(0xFF9CD5B4) : AppColors.forest,
    onPrimary: dark ? const Color(0xFF05281A) : Colors.white,
    secondary: AppColors.gold,
    onSecondary: AppColors.navy,
    surface: dark ? const Color(0xFF111A16) : AppColors.cream,
    onSurface: dark ? const Color(0xFFF3EFE6) : AppColors.navy,
    error: dark ? const Color(0xFFFFB4AB) : AppColors.emergency,
  );
  if (highContrast) {
    scheme = scheme.copyWith(
      primary: dark ? const Color(0xFFC8FFE0) : const Color(0xFF002B1A),
      surface: dark ? Colors.black : Colors.white,
      onSurface: dark ? Colors.white : Colors.black,
      outline: dark ? Colors.white : Colors.black,
    );
  }
  final cardColor = highContrast ? scheme.surface : (dark ? const Color(0xFF1B2721) : Colors.white);

  TextStyle style(double size, [FontWeight weight = FontWeight.w500]) => TextStyle(
    fontSize: size,
    fontWeight: weight,
    height: 1.35,
    color: scheme.onSurface,
    fontFamily: 'NotoSans',
    fontFamilyFallback: const ['NotoSansTelugu', 'NotoSansDevanagari'],
  );

  const buttonText = TextStyle(fontSize: 22, fontWeight: FontWeight.w700);
  final buttonShape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(18));

  return ThemeData(
    useMaterial3: true,
    // Bundled so Telugu and Hindi render without downloading fonts.
    fontFamily: 'NotoSans',
    fontFamilyFallback: const ['NotoSansTelugu', 'NotoSansDevanagari'],
    colorScheme: scheme,
    scaffoldBackgroundColor: scheme.surface,
    textTheme: TextTheme(
      headlineMedium: style(30, FontWeight.w700),
      headlineSmall: style(28, FontWeight.w700),
      titleLarge: style(24, FontWeight.w700),
      titleMedium: style(21, FontWeight.w600),
      bodyLarge: style(20),
      bodyMedium: style(18),
      bodySmall: style(16),
      labelLarge: style(20, FontWeight.w700),
    ),
    cardTheme: CardThemeData(
      color: cardColor,
      elevation: 0,
      margin: const EdgeInsets.symmetric(vertical: 8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(
          color: highContrast ? scheme.outline : scheme.outlineVariant,
          width: highContrast ? 2 : 1,
        ),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(88, 64),
        textStyle: buttonText,
        shape: buttonShape,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(88, 64),
        textStyle: buttonText,
        shape: buttonShape,
        side: BorderSide(color: scheme.primary, width: 2),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: const Size(64, 56),
        textStyle: const TextStyle(fontSize: 19, fontWeight: FontWeight.w600),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: cardColor,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
      contentPadding: const EdgeInsets.all(18),
    ),
    listTileTheme: const ListTileThemeData(minVerticalPadding: 12),
    appBarTheme: AppBarTheme(
      backgroundColor: scheme.surface,
      foregroundColor: scheme.onSurface,
      toolbarHeight: 68,
      scrolledUnderElevation: 0,
    ),
  );
}
