// Stage 1 Design System tokens (D-146).
//
// The approved light palette is design-system-stage1.md §2.1 and the dark
// palette §2.2. Token VALUES are approved under D-146 and must never be
// changed by feature code; D-149 adds the two contrast dispositions that
// constrain usage (textPrimary on light surfaceSecondary; no normal-size
// text on dark accent fills). Light/Dark/System are modes of the single
// D-146 skin (D-133/D-146); there is no second skin and no palette picker.
import 'package:flutter/material.dart';

/// Semantic Stage 1 tokens (D-146 §2.1/§2.2 token map).
class OniTokens {
  const OniTokens({
    required this.primary,
    required this.primaryPressed,
    required this.primaryContainer,
    required this.accent,
    required this.background,
    required this.surface,
    required this.surfaceSecondary,
    required this.textPrimary,
    required this.textSecondary,
    required this.border,
    required this.success,
    required this.warning,
    required this.danger,
    required this.info,
    required this.brightness,
  });

  final Color primary;
  final Color primaryPressed;
  final Color primaryContainer;
  final Color accent;
  final Color background;
  final Color surface;
  final Color surfaceSecondary;
  final Color textPrimary;
  final Color textSecondary;
  final Color border;
  final Color success;
  final Color warning;
  final Color danger;
  final Color info;
  final Brightness brightness;

  /// Approved light palette (D-146 §2.1).
  static const OniTokens light = OniTokens(
    primary: Color(0xFF596B45),
    primaryPressed: Color(0xFF465638),
    primaryContainer: Color(0xFFE5EBDD),
    accent: Color(0xFFC49A5A),
    background: Color(0xFFF3F0E8),
    surface: Color(0xFFFFFEFA),
    surfaceSecondary: Color(0xFFEAE5D8),
    textPrimary: Color(0xFF343B30),
    textSecondary: Color(0xFF686B60),
    border: Color(0xFFDDD9CC),
    success: Color(0xFF28734E),
    warning: Color(0xFF8A5B17),
    danger: Color(0xFFB33F3F),
    info: Color(0xFF356B91),
    brightness: Brightness.light,
  );

  /// Approved dark palette (D-146 §2.2).
  static const OniTokens dark = OniTokens(
    primary: Color(0xFFB8C99F),
    primaryPressed: Color(0xFFD0DDBD),
    primaryContainer: Color(0xFF34432D),
    accent: Color(0xFFD4AD70),
    background: Color(0xFF141A15),
    surface: Color(0xFF1D261E),
    surfaceSecondary: Color(0xFF263127),
    textPrimary: Color(0xFFF4F1E8),
    textSecondary: Color(0xFFB4B6A8),
    border: Color(0xFF3B493A),
    success: Color(0xFF75C49A),
    warning: Color(0xFFE4BD76),
    danger: Color(0xFFE58B83),
    info: Color(0xFF83B9DC),
    brightness: Brightness.dark,
  );

  /// Approved spacing scale (D-146 §4): 4/8/12/16/20/24/32 dp.
  static const double space4 = 4;
  static const double space8 = 8;
  static const double space12 = 12;
  static const double space16 = 16;
  static const double space20 = 20;
  static const double space24 = 24;
  static const double space32 = 32;

  /// Page gutter 16 dp; 12 dp is allowed only on constrained layouts.
  static const double pageGutter = 16;
  static const double compactGutter = 12;

  /// Radii (D-146 §4): cards 12–16, controls 10–12.
  static const double radiusCard = 14;
  static const double radiusControl = 11;

  /// Minimum touch target (D-146 §4): 48×48 dp.
  static const double minTouchTarget = 48;

  /// Compact-grid breakpoint for the financial overview (home §11.1):
  /// at 320 dp the 2×2 grid falls back to a single column.
  static const double compactGridBreakpoint = 321;

  /// Builds the Material scheme from the approved tokens. Restrained
  /// elevation only (D-146 §4); semantic status colors stay independent of
  /// the brand palette.
  ThemeData themeData() {
    final scheme = ColorScheme(
      brightness: brightness,
      primary: primary,
      onPrimary: brightness == Brightness.light ? surface : background,
      primaryContainer: primaryContainer,
      onPrimaryContainer: textPrimary,
      secondary: primary,
      onSecondary: brightness == Brightness.light ? surface : background,
      secondaryContainer: surfaceSecondary,
      onSecondaryContainer: textPrimary,
      surface: surface,
      onSurface: textPrimary,
      surfaceContainerHighest: surfaceSecondary,
      onSurfaceVariant: textSecondary,
      error: danger,
      onError: brightness == Brightness.light ? surface : background,
      outline: border,
      outlineVariant: border,
    );
    final base = ThemeData(useMaterial3: true, colorScheme: scheme);
    return base.copyWith(
      scaffoldBackgroundColor: background,
      // D-146 §3: Persian-first family with the approved system fallback.
      // Vazirmatn packaging/licensing verification (DS §9 item 2) has not
      // been completed in this build, so the approved fallback remains.
      textTheme: base.textTheme.apply(
        bodyColor: textPrimary,
        displayColor: textPrimary,
      ),
      dividerTheme: DividerThemeData(color: border, thickness: 1),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: textPrimary,
        contentTextStyle: TextStyle(
          color: brightness == Brightness.light ? surface : background,
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}

/// Token accessor for widgets.
extension OniTokensExtension on BuildContext {
  OniTokens get oniTokens => Theme.of(this).brightness == Brightness.dark
      ? OniTokens.dark
      : OniTokens.light;
}
