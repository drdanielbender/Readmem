import 'package:flutter/material.dart';

/// Farbe des Textmarkers; kennzeichnet überall in der App die Highlights.
const highlightYellow = Color(0xFFFFD84D);

/// Serifenschrift für Buchtitel und Zitate. Georgia gibt es auf iOS, auf
/// Android greift die Systemschrift "serif" (Noto Serif).
const _serif = 'Georgia';
const _serifFallback = ['serif'];

ThemeData buildTheme(Brightness brightness) {
  final light = brightness == Brightness.light;
  final scheme = ColorScheme.fromSeed(
    seedColor: const Color(0xFF8A5A2B),
    brightness: brightness,
  ).copyWith(
    surface: light ? const Color(0xFFFBF8F3) : const Color(0xFF16130F),
    surfaceContainerLow: light ? const Color(0xFFFFFFFF) : const Color(0xFF201C17),
    surfaceContainerHigh: light ? const Color(0xFFF1EBE2) : const Color(0xFF2B2620),
  );
  final base = ThemeData(colorScheme: scheme, useMaterial3: true);
  TextStyle? serif(TextStyle? style) => style?.copyWith(
        fontFamily: _serif,
        fontFamilyFallback: _serifFallback,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.2,
      );

  return base.copyWith(
    scaffoldBackgroundColor: scheme.surface,
    textTheme: base.textTheme.copyWith(
      displaySmall: serif(base.textTheme.displaySmall),
      headlineLarge: serif(base.textTheme.headlineLarge),
      headlineMedium: serif(base.textTheme.headlineMedium),
      headlineSmall: serif(base.textTheme.headlineSmall),
      titleLarge: serif(base.textTheme.titleLarge),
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
  );
}

/// Schrift für den Text eines Highlights.
TextStyle quoteStyle(BuildContext context) {
  final theme = Theme.of(context);
  return theme.textTheme.bodyLarge!.copyWith(
    fontFamily: _serif,
    fontFamilyFallback: _serifFallback,
    height: 1.5,
    color: theme.colorScheme.onSurface,
  );
}
