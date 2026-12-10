import 'package:flutter/material.dart';

/// Design tokens untuk Dashboard v2 (Liquid Glass).
/// Seluruh pasangan teks & permukaan menjaga rasio kontras WCAG AA (>= 4,5:1).
class DashboardV2Tokens {
  DashboardV2Tokens._();

  // ---------------------------------------------------------------------------
  // 1. SOLID BACKGROUND
  // ---------------------------------------------------------------------------
  static const Color backgroundLight = Color(0xFFF2F7FA);
  static const Color backgroundDark = Color(0xFF0B1725);

  // ---------------------------------------------------------------------------
  // 2. TIPOGRAFI & IKON (WCAG AA >= 4.5:1 Verified)
  // ---------------------------------------------------------------------------
  static const Color eyebrowBlue = Color(0xFF006B32);
  static const Color eyebrowBlueDark = Color(0xFF31B86B);

  static const Color textPrimary = Color(0xFF0A2540);
  static const Color textPrimaryDark = Color(0xFFF8FAFC);

  static const Color textSubheading = Color(0xFF1E3A5F);
  static const Color textSubheadingDark = Color(0xFFCBD5E1);

  static const Color textSubtitle = Color(0xFF2A3E5C);
  static const Color textSubtitleDark = Color(0xFFCBD5E1);

  static const Color iconPrimary = Color(0xFF007A38);
  static const Color iconPrimaryDark = Color(0xFF31B86B);

  static const Color chevron = Color(0xFF536F80);
  static const Color chevronDark = Color(0xFFA9C0CC);

  static const Color tintedSubtitle = Color(0xFFE8F4EA);
  static const Color tintedArrowIcon = Color(0xFF006B32);
  static const Color statusInfoBackground = tintedSubtitle;
  static const Color statusInfo = tintedArrowIcon;

  static Color eyebrow(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
          ? eyebrowBlueDark
          : eyebrowBlue;

  static Color primaryText(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
          ? textPrimaryDark
          : textPrimary;

  static Color subheadingText(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
          ? textSubheadingDark
          : textSubheading;

  static Color subtitleText(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
          ? textSubtitleDark
          : textSubtitle;

  static Color primaryIcon(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
          ? iconPrimaryDark
          : iconPrimary;

  static Color chevronColor(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? chevronDark : chevron;

  // ---------------------------------------------------------------------------
  // 3. PARAMETER GLASS & WARNA PERMUKAAN
  // ---------------------------------------------------------------------------
  static const double blurDefault = 25.0;
  static const double saturationDefault = 1.85;

  static const double blurBar = 30.0;
  static const double saturationBar = 2.0;

  static const double blurStandard = 16.0;

  static const Color tintedSurface = Color.fromRGBO(0, 107, 50, 0.96);

  static const Color fallbackWhite = Color.fromRGBO(255, 255, 255, 0.85);
  static const Color fallbackDark = Color.fromRGBO(20, 37, 54, 0.92);

  static const BoxShadow glassShadow = BoxShadow(
    offset: Offset(0, 18),
    blurRadius: 40,
    color: Color.fromRGBO(0, 78, 40, 0.18),
  );

  static const BoxShadow logoCapsuleShadow = BoxShadow(
    offset: Offset(0, 10),
    blurRadius: 24,
    color: Color.fromRGBO(0, 78, 40, 0.12),
  );

  static const BoxShadow navActiveShadow = BoxShadow(
    offset: Offset(0, 8),
    blurRadius: 18,
    color: Color.fromRGBO(0, 78, 40, 0.24),
  );
}
