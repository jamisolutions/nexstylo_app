import 'package:flutter/material.dart';

/// Spacing, radii and sizing tokens used across the app.
class AppSizes {
  AppSizes._();

  // Horizontal screen padding used everywhere (~16 lp).
  static const double screenPadding = 16;

  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 24;

  static const double radiusSm = 8;
  static const double radiusMd = 12;
  static const double radiusLg = 16;
  static const double radiusXl = 20;
  static const double radiusPill = 100;

  static const double buttonHeight = 54;
  static const double iconBtn = 40;

  static const EdgeInsets screenH = EdgeInsets.symmetric(
    horizontal: screenPadding,
  );
}
