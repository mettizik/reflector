import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../data/emotions.dart';
import '../data/modules.dart';
import '../data/palette.dart';

Path _polar(double Function(double) fn) {
  const n = 180;
  final p = Path();
  for (var i = 0; i < n; i++) {
    final t = 2 * math.pi * i / n;
    final r = fn(t);
    final x = r * math.cos(t);
    final y = r * math.sin(t);
    if (i == 0) {
      p.moveTo(x, y);
    } else {
      p.lineTo(x, y);
    }
  }
  return p..close();
}

Path _star() {
  final p = Path();
  for (var i = 0; i < 16; i++) {
    final t = -math.pi / 2 + math.pi * i / 8;
    final r = i.isEven ? 82.0 : 52.0;
    final x = r * math.cos(t);
    final y = r * math.sin(t);
    if (i == 0) {
      p.moveTo(x, y);
    } else {
      p.lineTo(x, y);
    }
  }
  return p..close();
}

final Map<ShapeKind, Path> _paths = {
  ShapeKind.star: _star(),
  ShapeKind.flower: _polar((t) => 76 + 18 * math.cos(6 * t)),
  ShapeKind.clover: _polar((t) => 80 + 14 * math.cos(4 * t + math.pi / 4)),
  ShapeKind.pebble: _polar((t) => 82 + 9 * math.cos(3 * t + 0.6)),
};

/// Форма заданого виду й кольору.
class ShapeMark extends StatelessWidget {
  const ShapeMark({super.key, required this.kind, required this.color, required this.size});

  final ShapeKind kind;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _ShapePainter(kind, color)),
    );
  }
}

/// Форма обраної емоції: зірка, квітка, чотирилисник або галька.
class EmotionShape extends StatelessWidget {
  const EmotionShape({super.key, required this.emotion, required this.size});

  final Emotion emotion;
  final double size;

  @override
  Widget build(BuildContext context) => ShapeMark(kind: emotion.kind, color: emotion.color, size: size);
}

const double _markLightness = 0.74;
const double _markChroma = 0.13;

/// Colour of a module mark for [hue].
Color markColor(double hue) => Palette.oklch(_markLightness, _markChroma, hue);

/// Mark of a module (its shape in its colour); null when the module has no shape.
Widget? moduleMark(ModuleDef m, double size) =>
    m.shape == null ? null : ShapeMark(kind: m.shape!, color: markColor(m.hue), size: size);

class _ShapePainter extends CustomPainter {
  _ShapePainter(this.kind, this.color);

  final ShapeKind kind;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.translate(size.width / 2, size.height / 2);
    canvas.scale(size.width / 200);
    final path = _paths[kind]!;
    canvas.drawPath(path, Paint()..color = color..style = PaintingStyle.fill);
    if (kind == ShapeKind.star) {
      // Заокруглюємо гострі кути зірки.
      canvas.drawPath(
        path,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 12
          ..strokeJoin = StrokeJoin.round,
      );
    }
  }

  @override
  bool shouldRepaint(_ShapePainter old) => old.kind != kind || old.color != color;
}
