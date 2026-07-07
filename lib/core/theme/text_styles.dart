import 'package:flutter/material.dart';
import 'color_tokens.dart';

class TextStyles {
  // Display/Headings - Fraunces
  static const TextStyle displayLarge = TextStyle(
    fontFamily: 'Fraunces',
    fontSize: 32,
    fontWeight: FontWeight.w600,
    color: ColorTokens.textPrimary,
    letterSpacing: -0.5,
  );

  static const TextStyle displayMedium = TextStyle(
    fontFamily: 'Fraunces',
    fontSize: 24,
    fontWeight: FontWeight.w600,
    color: ColorTokens.textPrimary,
    letterSpacing: -0.5,
  );

  // Body/UI - Outfit / DM Sans
  static const TextStyle bodyLarge = TextStyle(
    fontFamily: 'Outfit',
    fontSize: 18,
    fontWeight: FontWeight.w400,
    color: ColorTokens.textPrimary,
    height: 1.6,
  );

  static const TextStyle bodyMedium = TextStyle(
    fontFamily: 'Outfit',
    fontSize: 16,
    fontWeight: FontWeight.w400,
    color: ColorTokens.textPrimary,
    height: 1.5,
  );

  static const TextStyle bodySmall = TextStyle(
    fontFamily: 'Outfit',
    fontSize: 14,
    fontWeight: FontWeight.w400,
    color: ColorTokens.textSecondary,
    height: 1.5,
  );
}
