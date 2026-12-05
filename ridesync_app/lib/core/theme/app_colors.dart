import 'package:flutter/material.dart';

/// Centralized Design Tokens for RideSync
/// To change the entire app's color palette, modify only this file.
class AppColors {
  // Brand Accents
  static const Color primary = Color(0xFFFFCD00); // Caterpillar Yellow (CAT Yellow)
  static const Color primaryDark = Color(0xFFE5B800); // Slightly darker CAT yellow for pressed states
  static const Color secondary = Color(0xFFE59B00); // Industrial Amber / Warning

  // Dark Cockpit Canvas & Surfaces
  static const Color background = Color(0xFF121216); // Deep Asphalt Dark (Anti-glare for riding)
  static const Color cardSurface = Color(0xFF1B1B22); // Industrial Surface for cards and drawers
  static const Color surfaceSubtle = Color(0xFF24242E); // Input fields, pills, secondary cards
  static const Color border = Color(0xFF2C2C38); // Gunmetal outlines and dividers

  // Typography & Content
  static const Color textPrimary = Color(0xFFFFFFFF); // High-contrast White for readability
  static const Color textSecondary = Color(0xFF9E9EB2); // Muted slate for subtitles
  static const Color textDisabled = Color(0xFF5E5E72); // Disabled state text

  // Functional & Safety
  static const Color success = Color(0xFF2ECC71); // Safe, connected, active convoy
  static const Color danger = Color(0xFFE63946); // SOS, emergency, critical straggler
  static const Color warning = Color(0xFFF39C12); // Speed limit, caution alert
}
