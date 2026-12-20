import 'package:flutter/material.dart';

class ColorTokens {
  // Base background and surfaces
  static const Color background = Color(0xFF0F0F14); // Deep charcoal
  static const Color surface = Color(0xFF1A1A2E); // Lighter charcoal for cards
  static const Color surfaceSubtle = Color(
    0xFF141422,
  ); // Deep subtle card background
  static const Color surfaceElevated = Color(0xFF222238); // Highlighted cards

  // Borders and glass highlights
  static const Color surfaceBorder = Color(0x1AFAF3E8); // Soft 10% ivory border
  static const Color surfaceBorderGlow = Color(
    0x3DF5A623,
  ); // 24% amber glow border

  // Accents
  static const Color primaryAccent = Color(0xFFF5A623); // Warm amber
  static const Color secondaryAccent = Color(0xFFE8836B); // Soft coral
  static const Color twilightPurple = Color(0xFF7A5980); // Dusk twilight purple

  // Text
  static const Color textPrimary = Color(0xFFFAF3E8); // Soft ivory
  static const Color textSecondary = Color(0xFFC8C8D4); // Muted lavender-gray
  static const Color textTertiary = Color(
    0x80C8C8D4,
  ); // 50% opacity lavender-gray

  // Status
  static const Color success = Color(0xFF7EC8A0); // Muted sage green
  static const Color danger = Color(0xFFD4836B); // Desaturated terracotta
}
