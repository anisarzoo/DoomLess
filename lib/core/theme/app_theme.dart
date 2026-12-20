import 'package:flutter/material.dart';
import 'color_tokens.dart';
import 'text_styles.dart';

/// Application Material 3 theme implementing DoomLess design tokens.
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
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: const BorderSide(color: ColorTokens.surfaceBorder, width: 1),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: ColorTokens.primaryAccent,
          foregroundColor: ColorTokens.background,
          elevation: 0,
          textStyle: TextStyles.dmSans(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: ColorTokens.background,
            height: 1.2,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
        ),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: ColorTokens.primaryAccent,
        inactiveTrackColor: ColorTokens.surfaceSubtle,
        thumbColor: ColorTokens.primaryAccent,
        overlayColor: ColorTokens.primaryAccent.withValues(alpha: 0.15),
        trackHeight: 6,
        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 10),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith<Color>((states) {
          if (states.contains(WidgetState.selected)) {
            return ColorTokens.background;
          }
          return ColorTokens.textSecondary;
        }),
        trackColor: WidgetStateProperty.resolveWith<Color>((states) {
          if (states.contains(WidgetState.selected)) {
            return ColorTokens.primaryAccent;
          }
          return ColorTokens.surfaceSubtle;
        }),
        trackOutlineColor: WidgetStateProperty.all(ColorTokens.surfaceBorder),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyles.fraunces(
          fontSize: 22,
          fontWeight: FontWeight.w600,
          color: ColorTokens.textPrimary,
        ),
        iconTheme: const IconThemeData(color: ColorTokens.textPrimary),
      ),
    );
  }
}
