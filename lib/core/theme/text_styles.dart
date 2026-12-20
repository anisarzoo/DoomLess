import 'package:flutter/material.dart';
import 'color_tokens.dart';

/// Editorial typography backed by bundled offline `Fraunces` & `DM Sans` fonts.
class TextStyles {
  const TextStyles._();

  static const String displayFamily = 'Fraunces';
  static const String bodyFamily = 'DM Sans';

  /// Builds an optical-serif Fraunces display or numeral style.
  static TextStyle fraunces({
    double fontSize = 24,
    FontWeight fontWeight = FontWeight.w400,
    Color color = ColorTokens.textPrimary,
    double? letterSpacing,
    double? height,
    bool tabular = false,
  }) {
    return TextStyle(
      fontFamily: displayFamily,
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      letterSpacing: letterSpacing,
      height: height,
      fontFeatures: tabular ? const [FontFeature.tabularFigures()] : null,
    );
  }

  /// Builds a clean humanist DM Sans body or UI style.
  static TextStyle dmSans({
    double fontSize = 15,
    FontWeight fontWeight = FontWeight.w400,
    Color color = ColorTokens.textSecondary,
    double? letterSpacing,
    double? height = 1.5,
    bool tabular = false,
  }) {
    return TextStyle(
      fontFamily: bodyFamily,
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      letterSpacing: letterSpacing,
      height: height,
      fontFeatures: tabular ? const [FontFeature.tabularFigures()] : null,
    );
  }

  static final TextStyle displayLarge = fraunces(
    fontSize: 36,
    fontWeight: FontWeight.w400,
    letterSpacing: -0.8,
    height: 1.15,
  );

  static final TextStyle displayMedium = fraunces(
    fontSize: 26,
    fontWeight: FontWeight.w400,
    letterSpacing: -0.5,
    height: 1.2,
  );

  static final TextStyle bodyLarge = dmSans(
    fontSize: 16,
    color: ColorTokens.textSecondary,
    height: 1.55,
  );

  static final TextStyle bodyMedium = dmSans(
    fontSize: 14,
    color: ColorTokens.textSecondary,
    height: 1.5,
  );

  static final TextStyle bodySmall = dmSans(
    fontSize: 12,
    color: ColorTokens.textTertiary,
    height: 1.4,
  );
}
