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

  // Body/UI - Plus Jakarta Sans
  static TextStyle bodyLarge = GoogleFonts.plusJakartaSans(
    fontSize: 18,
    fontWeight: FontWeight.w400,
    color: ColorTokens.textPrimary,
    height: 1.6,
  );

  static TextStyle bodyMedium = GoogleFonts.plusJakartaSans(
    fontSize: 16,
    fontWeight: FontWeight.w400,
    color: ColorTokens.textPrimary,
    height: 1.5,
  );

  static TextStyle bodySmall = GoogleFonts.plusJakartaSans(
    fontSize: 14,
    fontWeight: FontWeight.w400,
    color: ColorTokens.textSecondary,
    height: 1.5,
  );
}
