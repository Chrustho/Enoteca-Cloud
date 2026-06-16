import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

// Palette del tema scuro: grigio carbone + un unico accento oro.
class AppColors {
  static const background = Color(0xFF121316); // scaffold
  static const surface = Color(0xFF17181B);    // card, input, pannelli
  static const border = Color(0xFF232427);     // bordi, filetti, divisori
  static const gold = Color(0xFF8A6F3C);       // unico accento
  static const cream = Color(0xFFE8E8EA);      // testo primario
  static const muted = Color(0xFF86878C);      // testo secondario/metadati

  // gradini tonali M3: stesso carbone, lightness crescente (nessun nuovo hue)
  static const surfaceContainer = Color(0xFF1C1D21);     // contenitori, chip
  static const surfaceContainerHigh = Color(0xFF26272B); // elementi sollevati (tier sopra surfaceContainer; distinto da border)

  // vecchi nomi che alcune schermate usano ancora: li faccio puntare all'oro
  // e a una superficie scura, così non devo cambiarle tutte e resta un solo accento
  static const terracotta = gold;
  static const bordeaux = Color(0xFF1B1C1F);
}

ThemeData costruisciTema() {
  const scheme = ColorScheme.dark(
    primary: AppColors.gold,
    onPrimary: AppColors.background,
    secondary: AppColors.gold,
    onSecondary: AppColors.background,
    surface: AppColors.surface,
    onSurface: AppColors.cream,
    error: AppColors.cream,
    onError: AppColors.background,
    outline: AppColors.border,
    surfaceContainerHighest: AppColors.surfaceContainerHigh,
    secondaryContainer: AppColors.surfaceContainer,
    onSecondaryContainer: AppColors.gold,
  );

  final base = ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.background,
    canvasColor: AppColors.background,
    dividerColor: AppColors.border,
  );

  final serif = GoogleFonts.cormorantGaramond(color: AppColors.cream);
  final body = GoogleFonts.inter(color: AppColors.cream);

  return base.copyWith(
    textTheme: base.textTheme.copyWith(
      displaySmall: serif.copyWith(fontWeight: FontWeight.w600, letterSpacing: -0.2),
      headlineMedium: serif.copyWith(fontWeight: FontWeight.w600),
      titleLarge: GoogleFonts.inter(
          color: AppColors.cream, fontSize: 16, fontWeight: FontWeight.w600),
      bodyMedium: body,
      bodySmall: body.copyWith(color: AppColors.muted),
      labelLarge: GoogleFonts.inter(
          color: AppColors.background, fontWeight: FontWeight.w600, letterSpacing: 0.2),
      labelSmall: GoogleFonts.inter(
          color: AppColors.gold,
          fontSize: 10,
          fontWeight: FontWeight.w600,
          letterSpacing: 1.2),
    ),
    cardTheme: CardThemeData(
      color: AppColors.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: const BorderSide(color: AppColors.border),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.gold,
        foregroundColor: AppColors.background,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: AppColors.cream),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.surface,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(6),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(6),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(6),
        borderSide: const BorderSide(color: AppColors.gold),
      ),
      labelStyle: const TextStyle(color: AppColors.muted),
    ),
    chipTheme: base.chipTheme.copyWith(
      backgroundColor: AppColors.surface,
      selectedColor: AppColors.gold,
      side: const BorderSide(color: AppColors.border),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      labelStyle: const TextStyle(color: AppColors.cream, fontSize: 12),
      secondaryLabelStyle: const TextStyle(color: AppColors.background),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.gold,
        foregroundColor: AppColors.background,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      ),
    ),
    searchBarTheme: SearchBarThemeData(
      backgroundColor: WidgetStatePropertyAll(AppColors.surfaceContainer),
      elevation: const WidgetStatePropertyAll(0),
      side: const WidgetStatePropertyAll(BorderSide(color: AppColors.border)),
      shape: WidgetStatePropertyAll(
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      ),
      textStyle: const WidgetStatePropertyAll(TextStyle(color: AppColors.cream)),
      hintStyle: const WidgetStatePropertyAll(TextStyle(color: AppColors.muted)),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        side: const WidgetStatePropertyAll(BorderSide(color: AppColors.border)),
        backgroundColor: WidgetStateProperty.resolveWith((s) =>
            s.contains(WidgetState.selected) ? AppColors.surfaceContainer : Colors.transparent),
        foregroundColor: WidgetStateProperty.resolveWith((s) =>
            s.contains(WidgetState.selected) ? AppColors.gold : AppColors.muted),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: AppColors.background,
      indicatorColor: AppColors.surfaceContainer,
      elevation: 0,
    ),
  );
}
