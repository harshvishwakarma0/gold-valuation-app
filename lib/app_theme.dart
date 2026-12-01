import 'package:flutter/material.dart';

class AppTheme {
  // ── Brand / Accent ─────────────────────────────────────────────────────────
  static const Color accent      = Color(0xFFF4C430); // spec: accent-yellow
  static const Color accentDark  = Color(0xFFD4A017);
  static const Color gold        = accent;
  static const Color goldDark    = accentDark;

  // ── Status ─────────────────────────────────────────────────────────────────
  static const Color success     = Color(0xFF4CAF50);
  static const Color danger      = Color(0xFFE57373); // spec: card-red

  // ── Task / Item Card Palette ───────────────────────────────────────────────
  static const Color cardGreen   = Color(0xFFD4E157);
  static const Color cardOrange  = Color(0xFFFFB74D);
  static const Color cardRed     = Color(0xFFE57373);
  static const Color cardGrey    = Color(0xFFCFD8DC);
  static const Color textOnLight = Color(0xFF1C1C1E); // text on pastel cards

  static const List<Color> itemCardColors = [
    cardGreen,
    cardOrange,
    cardGrey,
    cardRed,
  ];

  // ── Dark Palette ───────────────────────────────────────────────────────────
  static const Color bgPrimary     = Color(0xFF1C1C1E); // spec: bg-primary
  static const Color bgSecondary   = Color(0xFF2C2C2E); // spec: bg-secondary
  static const Color textPrimary   = Color(0xFFFFFFFF);
  static const Color textSecondary = Color(0xFF8E8E93);
  static const Color _darkBorder   = Color(0xFF3A3A3C);

  // ── Light Palette ──────────────────────────────────────────────────────────
  static const Color bgLight            = Color(0xFFF2F2F7);
  static const Color cardLight          = Color(0xFFFFFFFF);
  static const Color textPrimaryLight   = Color(0xFF1C1C1E);
  static const Color textSecondaryLight = Color(0xFF6C6C70);
  static const Color _lightBorder       = Color(0xFFD1D1D6);

  // Backwards-compat aliases used across the codebase
  static const Color surface          = bgPrimary;
  static const Color surfaceLight     = bgLight;
  static const Color surfaceCard      = bgSecondary;
  static const Color surfaceCardLight = cardLight;

  // ── Dark Theme ─────────────────────────────────────────────────────────────
  static ThemeData get dark => ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        fontFamily: 'Inter',
        colorScheme: const ColorScheme.dark(
          primary: accent,
          secondary: accentDark,
          surface: bgSecondary,
          onPrimary: textOnLight,
          onSurface: textPrimary,
          outline: _darkBorder,
          error: danger,
        ),
        scaffoldBackgroundColor: bgPrimary,
        cardTheme: CardThemeData(
          color: bgSecondary,
          elevation: 0,
          shadowColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(30),
          ),
          margin: const EdgeInsets.only(bottom: 16),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: bgPrimary,
          foregroundColor: textPrimary,
          elevation: 0,
          centerTitle: false,
          titleTextStyle: TextStyle(
            fontFamily: 'Inter',
            color: textPrimary,
            fontSize: 28,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.5,
            height: 1.2,
          ),
          iconTheme: IconThemeData(color: textPrimary, size: 24),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: bgSecondary,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: _darkBorder),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: accent, width: 1.5),
          ),
          labelStyle: const TextStyle(
              color: textSecondary, fontFamily: 'Inter', fontSize: 14),
          hintStyle: const TextStyle(
              color: textSecondary, fontFamily: 'Inter', fontSize: 14),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          prefixIconColor: textSecondary,
          suffixIconColor: textSecondary,
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: accent,
            foregroundColor: textOnLight,
            minimumSize: const Size(double.infinity, 56),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(30)),
            elevation: 0,
            textStyle: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            foregroundColor: textPrimary,
            side: const BorderSide(color: _darkBorder),
            minimumSize: const Size(double.infinity, 56),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(30)),
            textStyle: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        dividerTheme: const DividerThemeData(color: _darkBorder, space: 1),
        textTheme: const TextTheme(
          // H1 / Hero — 28px 700
          displayLarge: TextStyle(
              fontFamily: 'Inter',
              color: textPrimary,
              fontWeight: FontWeight.w700,
              fontSize: 28,
              height: 1.2,
              letterSpacing: -0.5),
          // H2 / Card Title — 20px 600
          displayMedium: TextStyle(
              fontFamily: 'Inter',
              color: textPrimary,
              fontWeight: FontWeight.w600,
              fontSize: 20,
              height: 1.3),
          // H3 / Section — 18px 600
          titleLarge: TextStyle(
              fontFamily: 'Inter',
              color: textPrimary,
              fontWeight: FontWeight.w600,
              fontSize: 18,
              height: 1.3),
          // Body Primary — 16px 400
          titleMedium: TextStyle(
              fontFamily: 'Inter',
              color: textPrimary,
              fontWeight: FontWeight.w400,
              fontSize: 16,
              height: 1.5),
          bodyLarge: TextStyle(
              fontFamily: 'Inter',
              color: textPrimary,
              fontSize: 16,
              height: 1.5),
          // Body Secondary — 14px 400
          bodyMedium: TextStyle(
              fontFamily: 'Inter',
              color: textSecondary,
              fontSize: 14,
              height: 1.4),
          // Button / Tag — 14px 600
          labelLarge: TextStyle(
              fontFamily: 'Inter',
              color: textOnLight,
              fontWeight: FontWeight.w600,
              fontSize: 14,
              height: 1.0),
          labelSmall: TextStyle(
              fontFamily: 'Inter',
              color: textSecondary,
              fontSize: 11,
              letterSpacing: 0.8),
        ),
      );

  // ── Light Theme ────────────────────────────────────────────────────────────
  static ThemeData get light => ThemeData(
        useMaterial3: true,
        brightness: Brightness.light,
        fontFamily: 'Inter',
        colorScheme: const ColorScheme.light(
          primary: accent,
          secondary: accentDark,
          surface: cardLight,
          onPrimary: textOnLight,
          onSurface: textPrimaryLight,
          outline: _lightBorder,
          error: danger,
        ),
        scaffoldBackgroundColor: bgLight,
        cardTheme: CardThemeData(
          color: cardLight,
          elevation: 0,
          shadowColor: Colors.black12,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(30),
          ),
          margin: const EdgeInsets.only(bottom: 16),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: bgLight,
          foregroundColor: textPrimaryLight,
          elevation: 0,
          centerTitle: false,
          titleTextStyle: TextStyle(
            fontFamily: 'Inter',
            color: textPrimaryLight,
            fontSize: 28,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.5,
            height: 1.2,
          ),
          iconTheme: IconThemeData(color: textPrimaryLight, size: 24),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: cardLight,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: _lightBorder),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: accent, width: 1.5),
          ),
          labelStyle: const TextStyle(
              color: textSecondaryLight, fontFamily: 'Inter', fontSize: 14),
          hintStyle: const TextStyle(
              color: textSecondaryLight, fontFamily: 'Inter', fontSize: 14),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          prefixIconColor: textSecondaryLight,
          suffixIconColor: textSecondaryLight,
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: accent,
            foregroundColor: textOnLight,
            minimumSize: const Size(double.infinity, 56),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(30)),
            elevation: 0,
            textStyle: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            foregroundColor: textPrimaryLight,
            side: const BorderSide(color: _lightBorder),
            minimumSize: const Size(double.infinity, 56),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(30)),
            textStyle: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        dividerTheme: const DividerThemeData(color: _lightBorder, space: 1),
        textTheme: const TextTheme(
          displayLarge: TextStyle(
              fontFamily: 'Inter',
              color: textPrimaryLight,
              fontWeight: FontWeight.w700,
              fontSize: 28,
              height: 1.2,
              letterSpacing: -0.5),
          displayMedium: TextStyle(
              fontFamily: 'Inter',
              color: textPrimaryLight,
              fontWeight: FontWeight.w600,
              fontSize: 20,
              height: 1.3),
          titleLarge: TextStyle(
              fontFamily: 'Inter',
              color: textPrimaryLight,
              fontWeight: FontWeight.w600,
              fontSize: 18,
              height: 1.3),
          titleMedium: TextStyle(
              fontFamily: 'Inter',
              color: textPrimaryLight,
              fontWeight: FontWeight.w400,
              fontSize: 16,
              height: 1.5),
          bodyLarge: TextStyle(
              fontFamily: 'Inter',
              color: textPrimaryLight,
              fontSize: 16,
              height: 1.5),
          bodyMedium: TextStyle(
              fontFamily: 'Inter',
              color: textSecondaryLight,
              fontSize: 14,
              height: 1.4),
          labelLarge: TextStyle(
              fontFamily: 'Inter',
              color: textOnLight,
              fontWeight: FontWeight.w600,
              fontSize: 14,
              height: 1.0),
          labelSmall: TextStyle(
              fontFamily: 'Inter',
              color: textSecondaryLight,
              fontSize: 11,
              letterSpacing: 0.8),
        ),
      );
}

const kKarats = ['24k', '22k', '18k', '14k'];
