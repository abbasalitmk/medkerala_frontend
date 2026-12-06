import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  // Brand & core semantic colours (docs/05_UI_UX_DESIGN_SYSTEM.md §2.1)
  static const Color primary = Color(0xFFC62828);
  static const Color primaryContainer = Color(0xFFFFDAD6);
  static const Color onPrimary = Color(0xFFFFFFFF);
  static const Color onPrimaryContainer = Color(0xFF410002);

  static const Color secondary = Color(0xFF00796B);
  static const Color secondaryContainer = Color(0xFFB2DFDB);
  static const Color onSecondary = Color(0xFFFFFFFF);
  static const Color onSecondaryContainer = Color(0xFF00201C);

  // Module accents
  static const Color moduleBlood = Color(0xFFB71C1C);
  static const Color moduleHospital = Color(0xFF1565C0);
  static const Color moduleAmbulance = Color(0xFFEF6C00);
  static const Color moduleEmergency = Color(0xFF6A1B9A);

  // Status & urgency
  static const Color success = Color(0xFF2E7D32);
  static const Color warning = Color(0xFFF9A825);
  static const Color error = Color(0xFFD32F2F);
  static const Color info = Color(0xFF0277BD);

  static const Color urgencyCritical = Color(0xFFC62828);
  static const Color urgencyUrgent = Color(0xFFEF6C00);
  static const Color urgencyPlanned = Color(0xFF1565C0);

  // Light surfaces & text
  static const Color surface = Color(0xFFFFFFFF);
  static const Color background = Color(0xFFF7F8FA);
  static const Color outline = Color(0xFFDADCE0);
  static const Color textPrimary = Color(0xFF1C1B1F);
  static const Color textSecondary = Color(0xFF5F6368);
  static const Color textDisabled = Color(0xFF9AA0A6);

  // Dark surfaces & text
  static const Color darkSurface = Color(0xFF1A1C1E);
  static const Color darkBackground = Color(0xFF111315);
  static const Color darkOutline = Color(0xFF3C4043);
  static const Color darkTextPrimary = Color(0xFFE8EAED);
  static const Color darkTextSecondary = Color(0xFF9AA0A6);
}
