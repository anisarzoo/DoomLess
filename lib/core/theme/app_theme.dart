import 'package:flutter/material.dart';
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
      textTheme: const TextTheme(
        displayLarge: TextStyles.displayLarge,
        displayMedium: TextStyles.displayMedium,
        bodyLarge: TextStyles.bodyLarge,
        bodyMedium: TextStyles.bodyMedium,
        bodySmall: TextStyles.bodySmall,
      ),
      cardTheme: CardThemeData(
        color: ColorTokens.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
          fontFamily: 'Fraunces',
          fontSize: 24,
          fontWeight: FontWeight.bold,
          color: ColorTokens.textPrimary,
        ),
        iconTheme: IconThemeData(color: ColorTokens.textPrimary),
      ),
    );
  }
}
