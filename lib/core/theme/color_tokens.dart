import 'package:flutter/material.dart';

/// Refined dusk color palette staying faithful to the DoomLess design system.
///
/// Uses tonal separation and whisper-thin ivory hairlines rather than harsh
/// borders or pure `#000000` / `#FFFFFF`.
class ColorTokens {
  const ColorTokens._();

  // Base atmospheric obsidian & charcoal surfaces
  static const Color background = Color(0xFF0E0E13); // Deep velvet charcoal
  static const Color backgroundDeep = Color(0xFF0A0A0F); // Soft shadow tone
  static const Color surface = Color(0xFF181723); // Primary tonal surface
  static const Color surfaceSubtle = Color(0xFF13121C); // Recessed surface
  static const Color surfaceElevated = Color(0xFF211F30); // Active surface

  // Delicate hairlines & atmospheric specular edges (replaces harsh borders)
  static const Color hairline = Color(0x10FAF3E8); // ~6% soft ivory
  static const Color surfaceBorder = Color(0x14FAF3E8); // ~8% soft ivory
  static const Color surfaceBorderGlow = Color(0x38F5A623); // ~22% amber tint

  // Luminous dusk accents
  static const Color primaryAccent = Color(0xFFF5A623); // Warm amber
  static const Color champagne = Color(0xFFFFF1D6); // Luminous warm highlight
  static const Color secondaryAccent = Color(0xFFE8836B); // Soft coral
  static const Color twilightPurple = Color(0xFF7A5980); // Dusk plum

  // Editorial typography inks
  static const Color textPrimary = Color(0xFFFAF3E8); // Soft ivory
  static const Color textSecondary = Color(0xFFB8B4C6); // Warm lavender-gray
  static const Color textTertiary = Color(0xFF757285); // Quiet muted slate

  // Status
  static const Color success = Color(0xFF7EC8A0); // Muted sage green
  static const Color danger = Color(0xFFD4836B); // Desaturated terracotta
}
