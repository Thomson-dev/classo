import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Text colours used across Classo.
class AppTextColors {
  static const dark = Color(0xFF1B2540); // headings, main text
  static const muted = Color(0xFF6B7280); // times, locations, hints
  static const accent = Color(0xFF3E64F0); // small blue labels
}

/// Text styles for the whole app customized with Manrope.
class AppTextTheme {
  static TextTheme get textTheme {
    return GoogleFonts.manropeTextTheme(
      const TextTheme(
        // "Morning, Scholar."
        headlineLarge: TextStyle(
          fontSize: 30,
          fontWeight: FontWeight.w800,
          color: AppTextColors.dark,
        ),
        // "Data Structures" (Up next card)
        headlineMedium: TextStyle(
          fontSize: 26,
          fontWeight: FontWeight.w800,
          color: AppTextColors.dark,
        ),
        // "The rest of your day"
        titleLarge: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w800,
          color: AppTextColors.dark,
        ),
        // "Design Studio", "Applied Statistics"
        titleMedium: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w700,
          color: AppTextColors.dark,
        ),
        // "3 classes. You've got this."
        bodyLarge: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w500,
          color: AppTextColors.muted,
        ),
        // "Tech Hall · Room 204"
        bodyMedium: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w500,
          color: AppTextColors.dark,
        ),
        // "12:30", "Arts Building · Studio 3"
        bodySmall: TextStyle(
          fontSize: 12,
          color: AppTextColors.muted,
        ),
        // "WEDNESDAY, 21 OCT", "UP NEXT"
        labelLarge: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.6,
          color: AppTextColors.accent,
        ),
        // "View week →", nav labels
        labelMedium: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: AppTextColors.accent,
        ),
      ),
    );
  }
}

class AppTheme {
  static ThemeData get light {
    return ThemeData(
      useMaterial3: true,
      fontFamily: GoogleFonts.manrope().fontFamily,
      textTheme: AppTextTheme.textTheme,
    );
  }
}