import 'package:flutter/material.dart';

import 'colors.dart';

/// Gives any widget access to the current theme's design tokens:
/// `AppTokens.of(context)`. Backed by [Theme.of(context).extension], so it
/// follows whatever [ThemeMode] MaterialApp is using — same mechanism
/// the interface used (`#phone-frame.dark` toggling the CSS variables).
class AppTokens extends ThemeExtension<AppTokens> {
  const AppTokens(this.colors);

  final AppColorTokens colors;

  static AppColorTokens of(BuildContext context) {
    return Theme.of(context).extension<AppTokens>()!.colors;
  }

  @override
  AppTokens copyWith({AppColorTokens? colors}) => AppTokens(colors ?? this.colors);

  @override
  AppTokens lerp(ThemeExtension<AppTokens>? other, double t) {
    // Tokens are swapped instantly on theme change (matches the interface, which
    // has no cross-fade when toggling dark mode), so no interpolation needed.
    if (other is! AppTokens) return this;
    return t < 0.5 ? this : other;
  }
}

ThemeData buildAppTheme(Brightness brightness) {
  final tokens = brightness == Brightness.dark ? AppColorTokens.dark : AppColorTokens.light;
  final base = brightness == Brightness.dark ? ThemeData.dark() : ThemeData.light();

  return base.copyWith(
    scaffoldBackgroundColor: tokens.surfaceAlt,
    colorScheme: base.colorScheme.copyWith(
      primary: AppBrandColors.primary,
      surface: tokens.surface,
      onSurface: tokens.ink,
    ),
    extensions: [AppTokens(tokens)],
    // the interface: body { font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", ... }
    // Flutter's platform default font is the closest equivalent — no custom
    // font family declared, matching the system-font-stack intent.
  );
}
