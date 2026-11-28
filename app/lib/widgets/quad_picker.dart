import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../data/field_image.dart';
import '../theme.dart';

/// Pleasantness x energy square with a draggable marker.
class QuadPicker extends StatelessWidget {
  const QuadPicker({super.key, required this.v, required this.e, required this.onChanged});

  final double v;
  final double e;
  final void Function(double v, double e) onChanged;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    final label = sans(13, w: 600, color: t.muted);
    return LayoutBuilder(
      builder: (context, c) {
        final side = math.min(c.maxWidth - 60, 360.0);
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('багато енергії', style: label),
            const SizedBox(height: 8),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                RotatedBox(quarterTurns: 3, child: Text('неприємно', style: label)),
                const SizedBox(width: 8),
                _square(side, t),
                const SizedBox(width: 8),
                RotatedBox(quarterTurns: 1, child: Text('приємно', style: label)),
              ],
            ),
            const SizedBox(height: 8),
            Text('мало енергії', style: label),
          ],
        );
      },
    );
  }

  Widget _square(double side, Tokens t) {
    void update(Offset p) => onChanged(
          (p.dx / side * 2 - 1).clamp(-1.0, 1.0).toDouble(),
          (1 - p.dy / side * 2).clamp(-1.0, 1.0).toDouble(),
        );
    return GestureDetector(
      onTapDown: (d) => update(d.localPosition),
      onPanStart: (d) => update(d.localPosition),
      onPanUpdate: (d) => update(d.localPosition),
      child: Container(
        width: side,
        height: side,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(34),
          boxShadow: [BoxShadow(color: t.shadow, blurRadius: 30, offset: const Offset(0, 8))],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(34),
          child: Stack(
            children: [
              const Positioned.fill(child: FieldBackdrop()),
              Positioned(
                left: (v + 1) / 2 * side - 17,
                top: (1 - e) / 2 * side - 17,
                child: IgnorePointer(
                  child: Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white,
                      border: Border.all(color: const Color(0xD91E2232), width: 4),
                      boxShadow: const [
                        BoxShadow(color: Color(0x4D000000), blurRadius: 10, offset: Offset(0, 2)),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
