import 'dart:math' as math;
import 'dart:ui' show Color;

/// Colours of the emotion field and tinted UI elements, computed in OKLCH.
///
/// Corner hues are interpolated around the centre along the shortest arc.
/// Colours are pale pastels near the centre and fully saturated at the edges.
class Palette {
  const Palette._();

  /// Corner definitions ordered by angle (degrees, counter-clockwise from +v):
  /// upper right, upper left, lower left, lower right.
  static const List<_Corner> _corners = [
    _Corner(45, 0.90, 0.20, 100),
    _Corner(135, 0.54, 0.23, 25),
    _Corner(225, 0.50, 0.22, 262),
    _Corner(315, 0.74, 0.21, 148),
  ];

  static const double _centerChroma = 0.04;
  static const double _centerLightness = 0.94;
  static const double _chromaRadius = 1.05;
  static const double _yellowHue = 98;
  static const double _yellowLightness = 0.90;

  static const Color textDark = Color(0xFF1C1D27);
  static const Color textLight = Color(0xFFFFFFFF);

  /// Hue (degrees) of the field point (v, e), both in [-1, 1].
  static double hue(double v, double e) => _blend(v, e).hue;

  /// Returns sRGB bytes for the point (v, e), both in [-1, 1].
  static List<int> rgb(double v, double e) {
    final b = _blend(v, e);
    final u = (v + 1) / 2;
    final w = (e + 1) / 2;
    var lightness = _bilinear(u, w, (c) => c.lightness);
    final yellow = math.max(0, 1 - (b.hue - _yellowHue).abs() / 45);
    lightness += yellow * (_yellowLightness - lightness);

    final r = (math.sqrt(v * v + e * e) / _chromaRadius).clamp(0.0, 1.0);
    final k = r * r * (3 - 2 * r);
    lightness = _centerLightness + (lightness - _centerLightness) * k;
    final chroma = _centerChroma + (b.chroma - _centerChroma) * k;
    return _toSrgb(lightness, chroma, b.hue);
  }

  /// A colour from OKLCH components (lightness 0..1, chroma, hue in degrees).
  static Color oklch(double lightness, double chroma, double hue) {
    final c = _toSrgb(lightness, chroma, hue);
    return Color.fromARGB(255, c[0], c[1], c[2]);
  }

  /// Light text where it is readable (contrast 4.5:1), otherwise very dark grey.
  static Color textOn(Color bg) {
    final lum = 0.2126 * _lin(bg.r) + 0.7152 * _lin(bg.g) + 0.0722 * _lin(bg.b);
    return 1.05 / (lum + 0.05) >= 4.5 ? textLight : textDark;
  }

  static double _lin(double v) =>
      v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();

  static ({double hue, double chroma}) _blend(double v, double e) {
    var theta = math.atan2(e, v) * 180 / math.pi;
    if (theta < 45) theta += 360;
    final i = _corners.lastIndexWhere((c) => c.angle <= theta);
    final a = _corners[i];
    final b = _corners[(i + 1) % _corners.length];
    final t = (theta - a.angle) / 90;
    var dh = (b.hue - a.hue) % 360;
    if (dh > 180) dh -= 360;
    return (hue: a.hue + dh * t, chroma: a.chroma + (b.chroma - a.chroma) * t);
  }

  static double _bilinear(double u, double w, double Function(_Corner) f) {
    final tr = f(_corners[0]);
    final tl = f(_corners[1]);
    final bl = f(_corners[2]);
    final br = f(_corners[3]);
    return (1 - u) * (1 - w) * bl + u * (1 - w) * br + (1 - u) * w * tl + u * w * tr;
  }

  static List<int> _toSrgb(double l, double c, double hueDeg) {
    var chroma = c;
    var lin = _linear(l, chroma, hueDeg);
    for (var n = 0; n < 16 && lin.any((x) => x < -0.001 || x > 1.001); n++) {
      chroma *= 0.92;
      lin = _linear(l, chroma, hueDeg);
    }
    return lin.map((x) => (_gamma(x.clamp(0.0, 1.0)) * 255).round()).toList();
  }

  static List<double> _linear(double l, double c, double hueDeg) {
    final h = hueDeg * math.pi / 180;
    final a = c * math.cos(h);
    final b = c * math.sin(h);
    final l_ = l + 0.3963377774 * a + 0.2158037573 * b;
    final m_ = l - 0.1055613458 * a - 0.0638541728 * b;
    final s_ = l - 0.0894841775 * a - 1.2914855480 * b;
    final lc = l_ * l_ * l_;
    final mc = m_ * m_ * m_;
    final sc = s_ * s_ * s_;
    return [
      4.0767416621 * lc - 3.3077115913 * mc + 0.2309699292 * sc,
      -1.2684380046 * lc + 2.6097574011 * mc - 0.3413193965 * sc,
      -0.0041960863 * lc - 0.7034186147 * mc + 1.7076147010 * sc,
    ];
  }

  static double _gamma(double x) =>
      x <= 0.0031308 ? 12.92 * x : 1.055 * math.pow(x, 1 / 2.4).toDouble() - 0.055;
}

class _Corner {
  const _Corner(this.angle, this.lightness, this.chroma, this.hue);

  final double angle;
  final double lightness;
  final double chroma;
  final double hue;
}
