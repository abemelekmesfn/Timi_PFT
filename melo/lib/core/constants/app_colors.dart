import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  // Brand Dark Green spectrum
  static const Color forestDeep = Color(0xFF072117);
  static const Color primary = Color(0xFF0E3B2B);
  static const Color primaryLight = Color(0xFF175740);
  static const Color emeraldAccent = Color(0xFF1F7454);
  static const Color emeraldSoft = Color(0xFFEAF2EE);
  static const Color emeraldBorder = Color(0xFFCDE0D6);

  // Pure White & Alabaster surfaces
  static const Color background = Color(0xFFF7F9F8);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceMuted = Color(0xFFF0F3F1);

  // Obsidian Black & Graphite neutrals
  static const Color black = Color(0xFF0A0D0B);
  static const Color charcoal = Color(0xFF141A16);
  static const Color slate = Color(0xFF28312B);
  static const Color textPrimary = Color(0xFF0A0D0B);
  static const Color textSecondary = Color(0xFF5B665E);
  static const Color border = Color(0xFFE3E8E4);

  // Semantic accents strictly within Dark Green / Black / White
  static const Color income = Color(0xFF136345);
  static const Color expense = Color(0xFF0D110F);

  // Report donut & progress palette strictly in Dark Green & Black shades
  static const List<Color> chartPalette = [
    Color(0xFF0E3B2B), // Deep forest green
    Color(0xFF0A0D0B), // Obsidian black
    Color(0xFF1B6449), // Rich emerald
    Color(0xFF2C3630), // Charcoal black
    Color(0xFF298763), // Bright dark green
    Color(0xFF505D55), // Slate charcoal
    Color(0xFF072117), // Midnight pine
  ];
}
