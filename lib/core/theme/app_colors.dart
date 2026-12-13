import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  // Brand & Stitch "Med Kerala Healthcare UI" semantic palette
  static const Color brandNavy = Color(0xFF0F294A);
  static const Color brandNavyDark = Color(0xFF071626);
  static const Color brandNavySurface = Color(0xFF102A47);

  // Emergency crimson (SOS, critical alerts, primary emergency CTA)
  static const Color primary = Color(0xFFBA1A1A);
  static const Color primaryContainer = Color(0xFFFFDAD6);
  static const Color onPrimary = Color(0xFFFFFFFF);
  static const Color onPrimaryContainer = Color(0xFF93000A);

  // Kerala Emerald (secondary clinical accent, verified states, LIVE badges)
  static const Color secondary = Color(0xFF006C49);
  static const Color emeraldBright = Color(0xFF10B981);
  static const Color secondaryContainer = Color(0xFFD1FAE5);
  static const Color onSecondary = Color(0xFFFFFFFF);
  static const Color onSecondaryContainer = Color(0xFF002114);

  // Tertiary Sky Blue
  static const Color tertiary = Color(0xFF0284C7);
  static const Color tertiaryContainer = Color(0xFFCCE5FF);

  // Module accents
  static const Color moduleBlood = Color(0xFFBA1A1A);
  static const Color moduleHospital = Color(0xFF0F294A);
  static const Color moduleAmbulance = Color(0xFF006C49);
  static const Color moduleEmergency = Color(0xFFC62828);

  // Status & urgency
  static const Color success = Color(0xFF006C49);
  static const Color warning = Color(0xFFD97706);
  static const Color error = Color(0xFFBA1A1A);
  static const Color info = Color(0xFF0284C7);

  static const Color urgencyCritical = Color(0xFFBA1A1A);
  static const Color urgencyUrgent = Color(0xFFD97706);
  static const Color urgencyPlanned = Color(0xFF0284C7);

  // Light surfaces & ink (Stitch ice-blue / clinical white tonal ladder)
  static const Color surface = Color(0xFFFFFFFF);
  static const Color background = Color(0xFFF8F9FF);
  static const Color surfaceTint = Color(0xFFEFF4FF);
  static const Color surfaceContainer = Color(0xFFE5EEFF);
  static const Color outline = Color(0xFFD8E1EE);
  static const Color textPrimary = Color(0xFF0B1C30);
  static const Color textSecondary = Color(0xFF44474E);
  static const Color textDisabled = Color(0xFF94A3B8);

  // Dark surfaces & text
  static const Color darkSurface = Color(0xFF121D2B);
  static const Color darkBackground = Color(0xFF071626);
  static const Color darkOutline = Color(0xFF26384E);
  static const Color darkTextPrimary = Color(0xFFF1F5F9);
  static const Color darkTextSecondary = Color(0xFF94A3B8);
}
