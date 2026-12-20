import 'package:flutter/material.dart';
import 'color_tokens.dart';
import 'text_styles.dart';

/// Refined Material 3 dark theme embodying DoomLess's editorial dusk aesthetic.
class AppTheme {
  const AppTheme._();

  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      fontFamily: TextStyles.bodyFamily,
      scaffoldBackgroundColor: ColorTokens.background,
      colorScheme: const ColorScheme.dark(
        surface: ColorTokens.surface,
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
      ),
      cardTheme: CardThemeData(
        color: ColorTokens.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: ColorTokens.primaryAccent,
          foregroundColor: ColorTokens.background,
          elevation: 0,
          shadowColor: Colors.transparent,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          textStyle: TextStyles.dmSans(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.1,
            color: ColorTokens.background,
            height: 1.2,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: ColorTokens.textPrimary,
          side: const BorderSide(color: ColorTokens.hairline, width: 1),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
        ),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: ColorTokens.primaryAccent,
        inactiveTrackColor: ColorTokens.surfaceElevated,
        thumbColor: ColorTokens.champagne,
        overlayColor: ColorTokens.primaryAccent.withValues(alpha: 0.12),
        trackHeight: 3,
        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
        tickMarkShape: SliderTickMarkShape.noTickMark,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyles.fraunces(
          fontSize: 22,
          fontWeight: FontWeight.w400,
          color: ColorTokens.textPrimary,
        ),
        iconTheme: const IconThemeData(color: ColorTokens.textPrimary),
      ),
    );
  }
}
