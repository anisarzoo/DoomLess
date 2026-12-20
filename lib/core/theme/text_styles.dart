import 'package:flutter/material.dart';
import 'color_tokens.dart';

/// Design-system typography backed by bundled local fonts (offline-first).
///
/// Families declared in `pubspec.yaml`:
/// - `Fraunces` (display & headings)
/// - `DM Sans` (body & UI)
class TextStyles {
  const TextStyles._();

  static const String displayFamily = 'Fraunces';
  static const String bodyFamily = 'DM Sans';

  /// Builds a Fraunces display or heading style.
  static TextStyle fraunces({
    double fontSize = 24,
    FontWeight fontWeight = FontWeight.w600,
    Color color = ColorTokens.textPrimary,
    double? letterSpacing,
    double? height,
  }) {
    return TextStyle(
      fontFamily: displayFamily,
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      letterSpacing: letterSpacing,
      height: height,
    );
  }

  /// Builds a DM Sans body or UI style.
  static TextStyle dmSans({
    double fontSize = 16,
    FontWeight fontWeight = FontWeight.w400,
    Color color = ColorTokens.textSecondary,
    double? letterSpacing,
    double? height = 1.5,
  }) {
    return TextStyle(
      fontFamily: bodyFamily,
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      letterSpacing: letterSpacing,
      height: height,
    );
  }

  static final TextStyle displayLarge = fraunces(
    fontSize: 32,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.5,
    height: 1.2,
  );

  static final TextStyle displayMedium = fraunces(
    fontSize: 24,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.5,
    height: 1.25,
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
    color: ColorTokens.textSecondary,
    height: 1.4,
  );
}
