import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'color_tokens.dart';
import 'text_styles.dart';

class AppTheme {
  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: ColorTokens.background,
      colorScheme: const ColorScheme.dark(
        surface: ColorTokens.background,
        primary: ColorTokens.primaryAccent,
        secondary: ColorTokens.secondaryAccent,
        error: ColorTokens.danger,
        onSurface: ColorTokens.textPrimary,
      ),
      textTheme: TextTheme(
        displayLarge: TextStyles.displayLarge,
        displayMedium: TextStyles.displayMedium,
        bodyLarge: TextStyles.bodyLarge,
        bodyMedium: TextStyles.bodyMedium,
        bodySmall: TextStyles.bodySmall,
      ).apply(
        fontFamily: GoogleFonts.plusJakartaSans().fontFamily,
      ),
      cardTheme: CardThemeData(
        color: ColorTokens.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: GoogleFonts.fraunces(
          fontSize: 24,
          fontWeight: FontWeight.bold,
          color: ColorTokens.textPrimary,
        ),
        iconTheme: const IconThemeData(color: ColorTokens.textPrimary),
      ),
    );
  }
}
