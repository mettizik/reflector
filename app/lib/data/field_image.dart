import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import 'emotions.dart';

Future<ui.Image>? _cache;

/// Маленька (48×48) картинка колірного поля; при розтягуванні згладжується.
Future<ui.Image> fieldImage() => _cache ??= _make();

Future<ui.Image> _make() {
  const n = 48;
  final bytes = Uint8List(n * n * 4);
  for (var j = 0; j < n; j++) {
    for (var i = 0; i < n; i++) {
      final c = emotionRgb(i / (n - 1) * 2 - 1, 1 - j / (n - 1) * 2);
      final k = (j * n + i) * 4;
      bytes[k] = c[0];
      bytes[k + 1] = c[1];
      bytes[k + 2] = c[2];
      bytes[k + 3] = 255;
    }
  }
  final completer = Completer<ui.Image>();
  ui.decodeImageFromPixels(bytes, n, n, ui.PixelFormat.rgba8888, completer.complete);
  return completer.future;
}

/// Колірне поле «приємність × енергія», що заповнює весь віджет.
class FieldBackdrop extends StatelessWidget {
  const FieldBackdrop({super.key, this.opacity = 1});

  final double opacity;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<ui.Image>(
      future: fieldImage(),
      builder: (context, snap) {
        if (!snap.hasData) return const SizedBox.expand();
        return Opacity(
          opacity: opacity,
          child: RawImage(
            image: snap.data,
            fit: BoxFit.fill,
            filterQuality: FilterQuality.medium,
            width: double.infinity,
            height: double.infinity,
          ),
        );
      },
    );
  }
}

/// Колірне поле, прив'язане до світу карти й розтягнуте на весь в'юпорт
/// (за межами світу крайні кольори продовжуються без видимого краю).
class WorldFieldBackdrop extends StatelessWidget {
  const WorldFieldBackdrop({
    super.key,
    required this.transform,
    required this.world,
    this.opacity = 0.17,
  });

  final TransformationController transform;

  /// Size of the map in logical pixels at scale 1.
  final Size world;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<ui.Image>(
      future: fieldImage(),
      builder: (context, snap) {
        final image = snap.data;
        if (image == null) return const SizedBox.expand();
        return CustomPaint(
          size: Size.infinite,
          painter: _WorldFieldPainter(transform, image, world, opacity),
        );
      },
    );
  }
}

class _WorldFieldPainter extends CustomPainter {
  _WorldFieldPainter(this.transform, this.image, this.world, this.opacity) : super(repaint: transform);

  final TransformationController transform;
  final ui.Image image;
  final Size world;
  final double opacity;

  @override
  void paint(Canvas canvas, Size size) {
    final matrix = transform.value.clone()
      ..scaleByDouble(world.width / image.width, world.height / image.height, 1, 1);
    final shader = ImageShader(
      image,
      TileMode.clamp,
      TileMode.clamp,
      matrix.storage,
      filterQuality: FilterQuality.medium,
    );
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = shader
        ..color = Color.fromRGBO(0, 0, 0, opacity),
    );
  }

  @override
  bool shouldRepaint(_WorldFieldPainter old) => old.image != image || old.opacity != opacity || old.world != world;
}
