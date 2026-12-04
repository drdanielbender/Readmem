import 'package:flutter/material.dart';

/// Readmem-Palette (siehe `design/brand`).
const brandPaper = Color(0xFFF6F3EE);
const brandEvergreen = Color(0xFF091E05);
const brandBrick = Color(0xFFAD2E24);
const brandBrickLight = Color(0xFFD9574B); // roter Text auf dunklem Grund
const brandSky = Color(0xFFA5C4D4);
const brandSteel = Color(0xFF8499B1);
const brandLavender = Color(0xFF7B6D8D);

/// Farbe des Textmarkers; kennzeichnet überall in der App die Highlights.
const highlightColor = brandBrick;

/// Schrift der ganzen App (liegt in assets/fonts, siehe pubspec.yaml).
const appFont = 'Manrope';

ThemeData buildTheme(Brightness brightness) {
  final light = brightness == Brightness.light;
  final scheme = ColorScheme.fromSeed(
    seedColor: brandBrick,
    brightness: brightness,
  ).copyWith(
    // Roter Text: im Dunkeln das hellere Ziegelrot, weil das Hauptrot auf
    // Ink Paper nur 2,8:1 Kontrast hätte (hell 4,7:1). Knöpfe und Flächen
    // bleiben über primaryContainer immer im Hauptrot.
    primary: light ? brandBrick : brandBrickLight,
    onPrimary: light ? brandPaper : const Color(0xFF161412),
    // Flächen wie der „Buch hinzufügen“-Knopf: immer das Haupt-Ziegelrot mit
    // hellem Text, statt des blassen Rosa, das Material sonst ableitet.
    primaryContainer: brandBrick,
    onPrimaryContainer: brandPaper,
    secondaryContainer: light ? brandSky : const Color(0xFF3A3631),
    onSecondaryContainer: light ? brandEvergreen : const Color(0xFFE8E2D8),
    tertiary: brandLavender,
    // Dunkel: „Ink Paper“, warmes Anthrazit wie ein Buch unter der Lampe.
    surface: light ? brandPaper : const Color(0xFF161412),
    onSurface: light ? brandEvergreen : const Color(0xFFF1EDE6),
    onSurfaceVariant: light ? const Color(0xFF5D6559) : const Color(0xFFABA49A),
    surfaceContainerLow: light ? const Color(0xFFFFFFFF) : const Color(0xFF211E1B),
    surfaceContainerHigh: light ? const Color(0xFFECE7DF) : const Color(0xFF2E2A26),
    outlineVariant: light ? const Color(0xFFE3DDD3) : const Color(0xFF3A3631),
  );
  final base = ThemeData(colorScheme: scheme, useMaterial3: true, fontFamily: appFont);
  // Überschriften fett und etwas enger, wie im Logo.
  TextStyle? heading(TextStyle? style) => style?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: -0.6,
      );

  return base.copyWith(
    scaffoldBackgroundColor: scheme.surface,
    textTheme: base.textTheme.copyWith(
      displaySmall: heading(base.textTheme.displaySmall),
      headlineLarge: heading(base.textTheme.headlineLarge),
      headlineMedium: heading(base.textTheme.headlineMedium),
      headlineSmall: heading(base.textTheme.headlineSmall),
      titleLarge: heading(base.textTheme.titleLarge),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: scheme.surface,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
      centerTitle: false,
      // Kleiner als der Standard, damit auch lange Titel neben einem Knopf
      // in die Leiste passen.
      titleTextStyle: base.textTheme.titleMedium?.copyWith(
        fontSize: 17,
        fontWeight: FontWeight.w600,
        color: scheme.onSurface,
      ),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      color: scheme.surfaceContainerLow,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.6)),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: scheme.surfaceContainerLow,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: scheme.outlineVariant),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: scheme.outlineVariant),
      ),
    ),
    chipTheme: base.chipTheme.copyWith(
      side: BorderSide(color: scheme.outlineVariant),
      shape: const StadiumBorder(),
    ),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: brandBrick,
      foregroundColor: brandPaper,
    ),
  );
}

/// Schrift für den Text eines Highlights: Manrope Medium (Regular wirkt auf
/// dem Bildschirm zu dünn) mit großzügigem Zeilenabstand.
TextStyle quoteStyle(BuildContext context) {
  final theme = Theme.of(context);
  return theme.textTheme.bodyLarge!.copyWith(
    fontSize: 17,
    fontWeight: FontWeight.w500,
    height: 1.55,
    letterSpacing: -0.15,
    color: theme.colorScheme.onSurface,
  );
}
