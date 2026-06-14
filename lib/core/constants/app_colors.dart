import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  static const Color primary = Color(0xFF6C63FF);
  static const Color primaryLight = Color(0xFF9B93FF);
  static const Color primaryDark = Color(0xFF4A43DD);
  static const Color accent = Color(0xFFFF79C6);

  static const Color background = Color(0xFFEEEEFF);
  static const Color surface = Colors.white;
  static const Color surfaceVariant = Color(0xFFF8F8FF);

  static const Color textPrimary = Color(0xFF1A1A2E);
  static const Color textSecondary = Color(0xFF8E8EAE);
  static const Color textLight = Color(0xFFB8B8D0);
  static const Color textOnPrimary = Colors.white;

  static const Color error = Color(0xFFFF5252);
  static const Color success = Color(0xFF52C87F);
  static const Color warning = Color(0xFFFFB347);

  static const Color divider = Color(0xFFEEEEF5);
  static const Color shadow = Color(0x1A6C63FF);

  // Category colors
  static const Color catFood = Color(0xFFFF6B6B);
  static const Color catShopping = Color(0xFFFFAD47);
  static const Color catTravel = Color(0xFF47ADFF);
  static const Color catUtilities = Color(0xFF9B59B6);
  static const Color catEntertainment = Color(0xFF2ECC71);
  static const Color catOthers = Color(0xFF95A5A6);

  static const LinearGradient primaryGradient = LinearGradient(
    colors: [Color(0xFF8B86F9), Color(0xFF6C63FF)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient accentGradient = LinearGradient(
    colors: [Color(0xFFFF79C6), Color(0xFFFF5BA8)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  /// Curated palette offered when the user creates a custom category.
  static const List<Color> palette = [
    Color(0xFFFF6B6B), // red
    Color(0xFFFFAD47), // orange
    Color(0xFFFFC542), // amber
    Color(0xFF2ECC71), // green
    Color(0xFF52C87F), // mint
    Color(0xFF47ADFF), // blue
    Color(0xFF6C63FF), // indigo
    Color(0xFF9B59B6), // purple
    Color(0xFFFF79C6), // pink
    Color(0xFF1ABC9C), // teal
    Color(0xFFE17055), // terracotta
    Color(0xFF95A5A6), // grey
  ];
}
