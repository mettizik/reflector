import 'package:flutter/material.dart';

import '../data/emotions.dart';
import '../theme.dart';
import 'emotion_shape.dart';

/// Selectable chip. Without [hue] it is neutral, with [hue] it is tinted;
/// [dashed] gives the outlined "add" look.
class PillChip extends StatelessWidget {
  const PillChip({
    super.key,
    required this.label,
    required this.onTap,
    this.on = false,
    this.dashed = false,
    this.hue,
  });

  final String label;
  final VoidCallback onTap;
  final bool on;
  final bool dashed;
  final double? hue;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    final tint = hue == null ? null : Tint.of(context, hue!);
    final Color bg;
    final Color fg;
    if (dashed) {
      bg = Colors.transparent;
      fg = t.muted;
    } else if (on) {
      bg = tint?.strong ?? t.accent;
      fg = tint?.fg ?? t.onAccent;
    } else {
      bg = tint?.bg ?? t.soft;
      fg = t.ink;
    }
    final text = Text(on && tint != null ? '✓ $label' : label,
        style: sans(15, w: 600, color: fg));
    final child = Container(
      padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 11),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(24)),
      child: text,
    );
    return GestureDetector(
      onTap: onTap,
      child: dashed ? CustomPaint(foregroundPainter: _DashedPill(t.line), child: child) : child,
    );
  }
}

/// Dashed outlined button for "+ add" actions.
class AddPill extends StatelessWidget {
  const AddPill({super.key, required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => PillChip(label: label, onTap: onTap, dashed: true);
}

class _DashedPill extends CustomPainter {
  _DashedPill(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(size.height / 2),
    ).deflate(0.75);
    final path = Path()..addRRect(rrect);
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    for (final m in path.computeMetrics()) {
      var d = 0.0;
      while (d < m.length) {
        canvas.drawPath(m.extractPath(d, d + 5), paint);
        d += 9;
      }
    }
  }

  @override
  bool shouldRepaint(_DashedPill old) => old.color != color;
}

/// Small non-interactive label tinted by [hue].
class TintBadge extends StatelessWidget {
  const TintBadge({
    super.key,
    required this.label,
    required this.hue,
    this.dot,
    this.radius = 14,
  });

  final String label;
  final double hue;
  final Color? dot;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final tint = Tint.of(context, hue);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
      decoration: BoxDecoration(color: tint.bg, borderRadius: BorderRadius.circular(radius)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (dot != null) ...[
            Container(
              width: 9,
              height: 9,
              decoration: BoxDecoration(
                color: dot,
                shape: BoxShape.circle,
                border: Border.all(color: tint.fg.withAlpha(90), width: 1),
              ),
            ),
            const SizedBox(width: 6),
          ],
          Text(label, style: sans(12, w: 700, color: tint.fg)),
        ],
      ),
    );
  }
}

/// Tinted pill with a text and an optional remove cross.
class RemovablePill extends StatelessWidget {
  const RemovablePill({
    super.key,
    required this.label,
    required this.hue,
    this.leading,
    this.onRemove,
    this.radius = 24,
  });

  final String label;
  final double hue;
  final Widget? leading;
  final VoidCallback? onRemove;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final tint = Tint.of(context, hue);
    return Container(
      padding: EdgeInsets.fromLTRB(leading != null ? 6 : 14, 5, onRemove != null ? 8 : 14, 5),
      decoration: BoxDecoration(color: tint.bg, borderRadius: BorderRadius.circular(radius)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (leading != null) ...[leading!, const SizedBox(width: 8)],
          Text(label, style: sans(14, w: 700, color: tint.fg)),
          if (onRemove != null) ...[
            const SizedBox(width: 4),
            GestureDetector(
              onTap: onRemove,
              behavior: HitTestBehavior.opaque,
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: Icon(Icons.close_rounded, size: 16, color: tint.fg.withAlpha(190)),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Emotion as a tinted pill with its shape; read-only when [onRemove] is null.
class EmotionPill extends StatelessWidget {
  const EmotionPill({super.key, required this.emotion, this.onRemove});

  final Emotion emotion;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) => RemovablePill(
        label: emotion.name,
        hue: emotion.hue,
        leading: EmotionShape(emotion: emotion, size: 28),
        onRemove: onRemove,
      );
}

/// Category pill ("#name").
class TagPill extends StatelessWidget {
  const TagPill({super.key, required this.name, required this.hue, this.onRemove});

  final String name;
  final double hue;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) =>
      RemovablePill(label: '#$name', hue: hue, onRemove: onRemove, radius: 14);
}
