import 'package:flutter/material.dart';

import 'data/palette.dart';

/// Colour tokens of the light and dark themes (warm palette, glass controls).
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
    required this.fill,
    required this.edge,
    required this.glow1,
    required this.glow2,
    required this.aura,
    required this.namePct,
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

  /// Translucent fill of glass controls and its hairline edge.
  final Color fill;
  final Color edge;

  /// Warm glows painted behind the whole app.
  final Color glow1;
  final Color glow2;

  /// Opacity of the drifting emotion colour field.
  final double aura;

  /// Share of the emotion colour in emotion names (the rest is ink).
  final double namePct;

  static const light = Tokens(
    bg: Color(0xFFFCF8F2),
    surf: Color(0xFFFFFDF9),
    ink: Color(0xFF2B211C),
    muted: Color(0xFF7B6B60),
    line: Color(0xFFE9DCCB),
    accent: Color(0xFFB4532A),
    onAccent: Color(0xFFFFFFFF),
    shadow: Color(0x2E5A3214),
    halo: 0.28,
    soft: Color(0xFFF5EADB),
    fill: Color(0xB8FFFFFF),
    edge: Color(0x24785028),
    glow1: Color(0x3DFFC9A0),
    glow2: Color(0x26FFB4B4),
    aura: 0.30,
    namePct: 0.58,
  );

  static const dark = Tokens(
    bg: Color(0xFF1B1613),
    surf: Color(0xFF2A221D),
    ink: Color(0xFFF6EDE3),
    muted: Color(0xFFB8A99B),
    line: Color(0xFF3D332B),
    accent: Color(0xFFF2C79B),
    onAccent: Color(0xFF1B1613),
    shadow: Color(0x80000000),
    halo: 0.22,
    soft: Color(0xFF33291F),
    fill: Color(0x12FFECDC),
    edge: Color(0x21FFECDC),
    glow1: Color(0x29FF965A),
    glow2: Color(0x21D25A78),
    aura: 0.26,
    namePct: 0.80,
  );

  static Tokens of(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? dark : light;
}

/// Shared sizes of the base controls; every widget takes its dimensions from here.
abstract final class Dim {
  /// Chips: regular (tags, options) and large (emotions with a shape).
  static const double chipH = 40;
  static const double chipLargeH = 48;
  static const double chipPadH = 16;
  static const double chipFont = 14;
  static const double chipShape = 28;
  static const double chipLargeShape = 36;

  /// Text buttons: regular (primary, secondary, inline with a field) and small.
  static const double buttonH = 52;
  static const double buttonSmallH = 40;
  static const double buttonFont = 15;

  /// Round icon buttons: header, compact, bottom navigation and the main floating one.
  static const double iconButton = 42;
  static const double iconButtonSmall = 32;
  static const double navButton = 58;
  static const double fab = 68;

  /// Corner radii: big cards and sheets, inner blocks (inputs, rows), badges.
  static const double rCard = 28;
  static const double rInner = 20;
  static const double rBadge = 14;

  /// Single-line input height (equals a regular button).
  static const double fieldH = buttonH;

  /// Opacity of the accent fill and border of accent glass controls.
  static const double accentFill = 0.26;
  static const double accentEdge = 0.5;

  /// Disabled controls: text opacity and the faint fill and edge that replace the normal ones.
  static const double disabledText = 0.5;
  static const double disabledFill = 0.04;
  static const double disabledEdge = 0.1;
}

/// Tinted colours derived from one hue and adapted to the theme.
class Tint {
  const Tint({
    required this.bg,
    required this.fg,
    required this.strong,
    required this.deep,
    required this.bar,
  });

  /// Soft background of a chip.
  final Color bg;

  /// Text on [bg] (contrast well above 4.5:1).
  final Color fg;

  /// Background of a selected chip (text is [fg]).
  final Color strong;

  /// Deeper end of the selected gradient.
  final Color deep;

  /// Fill of statistic bars.
  final Color bar;

  factory Tint.of(BuildContext context, double hue) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return dark
        ? Tint(
            bg: Palette.oklch(0.30, 0.06, hue),
            fg: Palette.oklch(0.90, 0.08, hue),
            strong: Palette.oklch(0.39, 0.10, hue),
            deep: Palette.oklch(0.33, 0.14, hue),
            bar: Palette.oklch(0.76, 0.15, hue),
          )
        : Tint(
            bg: Palette.oklch(0.95, 0.045, hue),
            fg: Palette.oklch(0.36, 0.11, hue),
            strong: Palette.oklch(0.87, 0.10, hue),
            deep: Palette.oklch(0.81, 0.14, hue),
            bar: Palette.oklch(0.54, 0.19, hue),
          );
  }

  /// Opaque pastel gradient of an unselected chip.
  LinearGradient get pastel => LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [bg, strong],
      );

  /// Gradient of a selected chip.
  LinearGradient get selected => LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [strong, deep],
      );

  /// Light translucent gradient of cards.
  LinearGradient get card => LinearGradient(
        begin: const Alignment(-1, -0.3),
        end: const Alignment(1, 0.3),
        colors: [withAlphaF(bg, 0.38), withAlphaF(strong, 0.5)],
      );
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
    seedColor: const Color(0xFFB4532A),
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
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: t.accent,
        minimumSize: const Size(0, Dim.buttonSmallH),
        padding: const EdgeInsets.symmetric(horizontal: Dim.chipPadH),
        textStyle: sans(Dim.buttonFont, w: 700),
        shape: const StadiumBorder(),
      ),
    ),
    checkboxTheme: CheckboxThemeData(
      fillColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? t.accent : Colors.transparent,
      ),
      checkColor: WidgetStatePropertyAll(t.onAccent),
      side: BorderSide(color: t.muted, width: 2),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? t.onAccent : t.muted,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? t.accent : t.soft,
      ),
      trackOutlineColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? Colors.transparent : t.line,
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: t.surf,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Dim.rCard)),
    ),
    pageTransitionsTheme: const PageTransitionsTheme(builders: {
      TargetPlatform.android: SlidePageTransitionsBuilder(),
      TargetPlatform.iOS: SlidePageTransitionsBuilder(),
      TargetPlatform.linux: SlidePageTransitionsBuilder(),
      TargetPlatform.macOS: SlidePageTransitionsBuilder(),
      TargetPlatform.windows: SlidePageTransitionsBuilder(),
    }),
  );
}

/// Slide-in page transition without any opacity layer (no flashing over frosted glass).
class SlidePageTransitionsBuilder extends PageTransitionsBuilder {
  const SlidePageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final enter = Tween<Offset>(begin: const Offset(1, 0), end: Offset.zero)
        .chain(CurveTween(curve: Curves.easeOutCubic))
        .animate(animation);
    final leave = Tween<Offset>(begin: Offset.zero, end: const Offset(-0.25, 0))
        .chain(CurveTween(curve: Curves.easeOutCubic))
        .animate(secondaryAnimation);
    return SlideTransition(position: leave, child: SlideTransition(position: enter, child: child));
  }
}
