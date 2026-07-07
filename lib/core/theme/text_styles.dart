import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'color_tokens.dart';

class TextStyles {
  // Display/Headings - Fraunces
  static TextStyle displayLarge = GoogleFonts.fraunces(
    fontSize: 32,
    fontWeight: FontWeight.w600,
    color: ColorTokens.textPrimary,
    letterSpacing: -0.5,
  );

  static TextStyle displayMedium = GoogleFonts.fraunces(
    fontSize: 24,
    fontWeight: FontWeight.w600,
    color: ColorTokens.textPrimary,
    letterSpacing: -0.5,
  );

  // Body/UI - DM Sans
  static TextStyle bodyLarge = GoogleFonts.dmSans(
    fontSize: 16,
    color: ColorTokens.textSecondary,
    height: 1.5,
  );

  static TextStyle bodyMedium = GoogleFonts.dmSans(
    fontSize: 14,
    color: ColorTokens.textSecondary,
    height: 1.4,
  );

  static TextStyle bodySmall = GoogleFonts.dmSans(
    fontSize: 12,
    color: ColorTokens.textSecondary,
    height: 1.3,
  );
}
