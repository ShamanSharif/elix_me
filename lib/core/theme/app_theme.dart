import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  // Brand Colors
  static const Color obsidianBlack = Color(0xFF0C0720);
  static const Color darkCard = Color(0xFF160F38);
  static const Color deepPurple = Color(0xFF6B38FB);
  static const Color accentPurple = Color(0xFF8B5CF6);
  static const Color mintGreen = Color(0xFF00E676);
  static const Color neonGreen = Color(0xFF00FFCC);
  static const Color warningOrange = Color(0xFFFF9100);
  static const Color errorRed = Color(0xFFD50000);
  static const Color textPrimary = Color(0xFFFFFFFF);
  static const Color textSecondary = Color(0xFFB3AEC6);

  // Gradients
  static const LinearGradient brandGradient = LinearGradient(
    colors: [deepPurple, accentPurple],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient successGradient = LinearGradient(
    colors: [mintGreen, neonGreen],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient backgroundGradient = LinearGradient(
    colors: [obsidianBlack, Color(0xFF130932)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      primaryColor: deepPurple,
      scaffoldBackgroundColor: obsidianBlack,
      cardColor: darkCard,
      colorScheme: const ColorScheme.dark(
        primary: deepPurple,
        secondary: neonGreen,
        surface: darkCard,
        error: errorRed,
      ),
      textTheme: TextTheme(
        headlineLarge: GoogleFonts.outfit(
          fontSize: 32,
          fontWeight: FontWeight.bold,
          color: textPrimary,
        ),
        headlineMedium: GoogleFonts.outfit(
          fontSize: 24,
          fontWeight: FontWeight.bold,
          color: textPrimary,
        ),
        titleLarge: GoogleFonts.outfit(
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: textPrimary,
        ),
        bodyLarge: GoogleFonts.inter(
          fontSize: 16,
          fontWeight: FontWeight.normal,
          color: textPrimary,
        ),
        bodyMedium: GoogleFonts.inter(
          fontSize: 14,
          fontWeight: FontWeight.normal,
          color: textSecondary,
        ),
        labelLarge: GoogleFonts.inter(
          fontSize: 14,
          fontWeight: FontWeight.bold,
          color: textPrimary,
        ),
      ),
      cardTheme: CardThemeData(
        color: darkCard,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: Color(0xFF2C2454), width: 1),
        ),
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: Colors.transparent,
        selectedItemColor: neonGreen,
        unselectedItemColor: textSecondary,
      ),
    );
  }
}
