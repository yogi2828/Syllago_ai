
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  // Dark Palette
  static const Color darkBg = Color(0xFF0B0F19);
  static const Color darkSurface = Color(0xFF1E293B);
  static const Color darkCard = Color(0x1F293780);

  static const Color primary = Color(0xFF4F46E5);
  static const Color secondary = Color(0xFF06B6D4);
  static const Color accent = Color(0xFF8B5CF6);
  static const Color emerald = Color(0xFF10B981);
  static const Color amber = Color(0xFFF59E0B);
  static const Color rose = Color(0xFFF43F5E);

  static const Color textPrimaryDark = Color(0xFFF3F4F6);
  static const Color textSecondaryDark = Color(0xFF9CA3AF);

  // Light Palette
  static const Color lightBg = Color(0xFFF3F4F6);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightCard = Color(0xEAECEF80);

  static const Color textPrimaryLight = Color(0xFF111827);
  static const Color textSecondaryLight = Color(0xFF4B5563);

  // Reusable Gradients
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [primary, accent],
  );

  static const LinearGradient secondaryGradient = LinearGradient(
    colors: [secondary, primary],
  );

  static const LinearGradient brandGradient = LinearGradient(
    colors: [primary, secondary, accent],
  );

  // Custom Glassmorphic Decoration
  static BoxDecoration glassDecoration({
    required BuildContext context,
    double radius = 16,
    double borderOpacity = 0.1,
    double bgOpacity = 0.08,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return BoxDecoration(
      color: isDark
          ? Colors.white.withValues(alpha: bgOpacity)
          : Colors.black.withValues(alpha: bgOpacity),
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(
        color: isDark
            ? Colors.white.withValues(alpha: borderOpacity)
            : Colors.black.withValues(alpha: borderOpacity),
        width: 1.5,
      ),
    );
  }

  // Dark Theme
  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      fontFamily: GoogleFonts.poppins().fontFamily,
      scaffoldBackgroundColor: darkBg,
      primaryColor: primary,

      colorScheme: const ColorScheme.dark(
        primary: primary,
        secondary: secondary,
        tertiary: accent,
        surface: darkSurface,
        error: Colors.redAccent,
      ),

      textTheme: ThemeData.dark().textTheme.copyWith(
        bodyLarge: GoogleFonts.poppins(
          color: textPrimaryDark,
        ),
        bodyMedium: GoogleFonts.poppins(
          color: textSecondaryDark,
        ),
        labelLarge: GoogleFonts.poppins(
          color: textPrimaryDark,
          fontWeight: FontWeight.w600,
        ),
      ),

      cardTheme: const CardThemeData(
        color: Color(0x991E293B),
        elevation: 0,
      ),

      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
          color: textPrimaryDark,
          fontSize: 20,
          fontWeight: FontWeight.bold,
        ),
        iconTheme: IconThemeData(
          color: textPrimaryDark,
        ),
      ),

      bottomNavigationBarTheme:
          const BottomNavigationBarThemeData(
        backgroundColor: darkBg,
        selectedItemColor: secondary,
        unselectedItemColor: textSecondaryDark,
        type: BottomNavigationBarType.fixed,
        elevation: 10,
      ),
    );
  }

  // Light Theme
  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      fontFamily: GoogleFonts.poppins().fontFamily,
      scaffoldBackgroundColor: lightBg,
      primaryColor: primary,

      colorScheme: const ColorScheme.light(
        primary: primary,
        secondary: secondary,
        tertiary: accent,
        surface: lightSurface,
        error: Colors.red,
      ),

      textTheme: ThemeData.light().textTheme.copyWith(
        bodyLarge: GoogleFonts.poppins(
          color: textPrimaryLight,
        ),
        bodyMedium: GoogleFonts.poppins(
          color: textSecondaryLight,
        ),
        labelLarge: GoogleFonts.poppins(
          color: textPrimaryLight,
          fontWeight: FontWeight.w600,
        ),
      ),

      cardTheme: const CardThemeData(
        color: lightSurface,
        elevation: 2,
      ),

      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
          color: textPrimaryLight,
          fontSize: 20,
          fontWeight: FontWeight.bold,
        ),
        iconTheme: IconThemeData(
          color: textPrimaryLight,
        ),
      ),

      bottomNavigationBarTheme:
          const BottomNavigationBarThemeData(
        backgroundColor: lightSurface,
        selectedItemColor: primary,
        unselectedItemColor: textSecondaryLight,
        type: BottomNavigationBarType.fixed,
        elevation: 10,
      ),
    );
  }
}
