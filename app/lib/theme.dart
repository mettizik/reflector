import 'package:flutter/material.dart';

import 'data/palette.dart';

/// Кольорові токени світлої й темної тем (ті самі, що в прототипі).
class Tokens {
  const Tokens({
    required this.bg,
    required this.surf,
    required this.ink,
    required this.muted,
    required this.line,
    required this.accent,
    required this.onAccent,
    required this.shadow,
    required this.halo,
    required this.soft,
  });

  final Color bg;
  final Color surf;
  final Color ink;
  final Color muted;
  final Color line;
  final Color accent;
  final Color onAccent;
  final Color shadow;
  final double halo;

  /// Background of unselected chips and similar soft controls.
  final Color soft;

  static const light = Tokens(
    bg: Color(0xFFF6F5FC),
    surf: Color(0xFFFFFFFF),
    ink: Color(0xFF1F2142),
    muted: Color(0xFF6A6E91),
    line: Color(0xFFDEDDF0),
    accent: Color(0xFF3B3F96),
    onAccent: Color(0xFFFFFFFF),
    shadow: Color(0x2E1E1B46),
    halo: 0.28,
    soft: Color(0xFFEEECF9),
  );

  static const dark = Tokens(
    bg: Color(0xFF181A2E),
    surf: Color(0xFF25284A),
    ink: Color(0xFFF0F1FC),
    muted: Color(0xFFA3A7C9),
    line: Color(0xFF363A64),
    accent: Color(0xFFCFD3FF),
    onAccent: Color(0xFF181A2E),
    shadow: Color(0x80000000),
    halo: 0.22,
    soft: Color(0xFF2D3158),
  );

  static Tokens of(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? dark : light;
}

/// Tinted colours of chips, derived from one hue and adapted to the theme.
class Tint {
  const Tint({required this.bg, required this.fg, required this.strong, required this.bar});

  /// Soft background of a chip.
  final Color bg;

  /// Text on [bg] (contrast well above 4.5:1).
  final Color fg;

  /// Background of a selected chip (text is [fg]).
  final Color strong;

  /// Fill of statistic bars.
  final Color bar;

  factory Tint.of(BuildContext context, double hue) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return dark
        ? Tint(
            bg: Palette.oklch(0.30, 0.06, hue),
            fg: Palette.oklch(0.90, 0.08, hue),
            strong: Palette.oklch(0.39, 0.10, hue),
            bar: Palette.oklch(0.76, 0.15, hue),
          )
        : Tint(
            bg: Palette.oklch(0.95, 0.045, hue),
            fg: Palette.oklch(0.36, 0.11, hue),
            strong: Palette.oklch(0.87, 0.10, hue),
            bar: Palette.oklch(0.54, 0.19, hue),
          );
  }
}

Color withAlphaF(Color c, double a) => c.withAlpha((a * 255).round());

FontWeight _fw(int w) {
  final i = (w ~/ 100).clamp(1, 9) - 1;
  return FontWeight.values[i];
}

/// Інтерфейсний шрифт (Manrope: 500, 600, 700).
TextStyle sans(double size, {int w = 500, Color? color, double? height}) =>
    TextStyle(
      fontFamily: 'Manrope',
      fontSize: size,
      fontWeight: _fw(w),
      color: color,
      height: height,
    );

/// Шрифт заголовків і пояснень (Literata: 400, 500).
TextStyle serif(double size, {int w = 500, Color? color, double? height}) =>
    TextStyle(
      fontFamily: 'Literata',
      fontSize: size,
      fontWeight: _fw(w),
      color: color,
      height: height,
    );

ThemeData buildTheme(Brightness b) {
  final t = b == Brightness.dark ? Tokens.dark : Tokens.light;
  final scheme = ColorScheme.fromSeed(
    seedColor: const Color(0xFF3B3F96),
    brightness: b,
  ).copyWith(
    surface: t.surf,
    onSurface: t.ink,
    primary: t.accent,
    onPrimary: t.onAccent,
    outline: t.line,
  );
  return ThemeData(
    useMaterial3: true,
    brightness: b,
    colorScheme: scheme,
    scaffoldBackgroundColor: t.bg,
    fontFamily: 'Manrope',
    splashFactory: NoSplash.splashFactory,
  );
}
