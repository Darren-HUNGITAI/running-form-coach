import 'package:flutter/widgets.dart';

/// Shared color tokens for the light and dark application themes.
class AppColorTokens {
  const AppColorTokens({
    required this.ink,
    required this.primary50,
    required this.primary100,
    required this.surface,
    required this.surfaceAlt,
    required this.surfaceChip,
    required this.surfaceChip2,
    required this.textMuted,
    required this.textMuted2,
    required this.textMuted3,
    required this.textMuted4,
    required this.borderC,
    required this.borderLight,
    required this.borderC2,
    required this.amberTintBg,
    required this.amberTintBorder,
    required this.emeraldTintBg,
    required this.emeraldTintBorder,
  });

  final Color ink;
  final Color primary50;
  final Color primary100;
  final Color surface;
  final Color surfaceAlt;
  final Color surfaceChip;
  final Color surfaceChip2;
  final Color textMuted;
  final Color textMuted2;
  final Color textMuted3;
  final Color textMuted4;
  final Color borderC;
  final Color borderLight;
  final Color borderC2;
  final Color amberTintBg;
  final Color amberTintBorder;
  final Color emeraldTintBg;
  final Color emeraldTintBorder;

  static const light = AppColorTokens(
    ink: Color(0xFF0B2530),
    primary50: Color(0xFFEEF2FF),
    primary100: Color(0xFFE0E7FF),
    surface: Color(0xFFFFFFFF),
    surfaceAlt: Color(0xFFF8FAFC),
    surfaceChip: Color(0xFFF1F5F9),
    surfaceChip2: Color(0xFFE2E8F0),
    textMuted: Color(0xFF94A3B8),
    textMuted2: Color(0xFF64748B),
    textMuted3: Color(0xFF475569),
    textMuted4: Color(0xFF334155),
    borderC: Color(0xFFE2E8F0),
    borderLight: Color(0xFFF1F5F9),
    borderC2: Color(0xFFCBD5E1),
    amberTintBg: Color(0xFFFFFBEB),
    amberTintBorder: Color(0xFFFDE68A),
    emeraldTintBg: Color(0xFFECFDF5),
    emeraldTintBorder: Color(0xFFA7F3D0),
  );

  static const dark = AppColorTokens(
    ink: Color(0xFFF1F5F9),
    primary50: Color(0x294F46E5),
    primary100: Color(0x474F46E5),
    surface: Color(0xFF1A2230),
    surfaceAlt: Color(0xFF10151F),
    surfaceChip: Color(0xFF232C3D),
    surfaceChip2: Color(0xFF2C3548),
    textMuted: Color(0xFF7C8AA0),
    textMuted2: Color(0xFF98A5BA),
    textMuted3: Color(0xFFB7C1D1),
    textMuted4: Color(0xFFCDD5E2),
    borderC: Color(0xFF2C3548),
    borderLight: Color(0xFF232C3D),
    borderC2: Color(0xFF3A4457),
    amberTintBg: Color(0x24D97706), // rgba(217,119,6,0.14)
    amberTintBorder: Color(0x66D97706), // rgba(217,119,6,0.4)
    emeraldTintBg: Color(0x24059669), // rgba(5,150,105,0.14)
    emeraldTintBorder: Color(0x66059669), // rgba(5,150,105,0.4)
  );
}

/// Product colors shared by both themes.
abstract final class AppBrandColors {
  static const primary = Color(0xFF4F46E5);
  static const primary600 = Color(0xFF4338CA);
  static const primary700 = Color(0xFF3730A3);
  static const gradientEnd = Color(0xFF7C3AED);

  static const gradientHeader = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [primary700, primary, gradientEnd],
  );
}

/// Fixed status and tier colors shared by both themes.
abstract final class AppStatusColors {
  static const statusMeasuredBg = Color(0xFFE0E7FF);
  static const statusMeasuredText = Color(0xFF3730A3);
  static const tierGoodText = Color(0xFF059669);
  static const tierFairText = Color(0xFFD97706);
  static const tierPoorText = Color(0xFFDC2626);

  static const tierGoodBadgeBg = Color(0xFFD1FAE5);
  static const tierGoodBadgeText = Color(0xFF047857);
  static const tierFairBadgeBg = Color(0xFFFEF3C7);
  static const tierFairBadgeText = Color(0xFFB45309);
  static const tierPoorBadgeBg = Color(0xFFFEE2E2);
  static const tierPoorBadgeText = Color(0xFFB91C1C);

  static const statusGoodBg = Color(0xFFD1FAE5);
  static const statusGoodText = Color(0xFF047857);
  static const statusModerateBg = Color(0xFFFEF3C7);
  static const statusModerateText = Color(0xFFB45309);
  static const statusHighBg = Color(0xFFFFEDD5);
  static const statusHighText = Color(0xFFC2410C);

  static const illusGood = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF10B981), Color(0xFF34D399)],
  );
  static const illusMeasured = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [AppBrandColors.primary600, AppBrandColors.gradientEnd],
  );
  static const illusModerate = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFD97706), Color(0xFFFBBF24)],
  );
  static const illusHigh = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFEA580C), Color(0xFFFB923C)],
  );
}
