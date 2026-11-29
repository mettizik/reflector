import 'package:flutter/material.dart';

import '../data/emotions.dart';
import '../theme.dart';
import 'emotion_shape.dart';

/// Selectable chip: opaque pastel gradient. Without [hue] it is neutral, with [hue] it is tinted.
class PillChip extends StatelessWidget {
  const PillChip({
    super.key,
    required this.label,
    required this.onTap,
    this.on = false,
    this.hue,
  });

  final String label;
  final VoidCallback onTap;
  final bool on;
  final double? hue;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    final tint = hue == null ? null : Tint.of(context, hue!);
    final BoxDecoration deco;
    final Color fg;
    if (tint != null) {
      fg = tint.fg;
      deco = BoxDecoration(
        gradient: on ? tint.selected : tint.pastel,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: on ? tint.fg : Colors.transparent),
      );
    } else if (on) {
      fg = t.ink;
      deco = BoxDecoration(
        color: withAlphaF(t.accent, 0.26),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: withAlphaF(t.accent, 0.5)),
      );
    } else {
      fg = t.ink;
      deco = _neutral(t, 24);
    }
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 11),
        decoration: deco,
        child: Text(on && tint != null ? '✓ $label' : label, style: sans(15, w: 600, color: fg)),
      ),
    );
  }
}

BoxDecoration _neutral(Tokens t, double radius) => BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [t.soft, Color.lerp(t.soft, t.ink, 0.2)!],
      ),
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: t.edge),
    );

/// Neutral pastel button for "+ add" actions.
class AddPill extends StatelessWidget {
  const AddPill({super.key, required this.label, required this.onTap, this.large = false});

  final String label;
  final VoidCallback onTap;

  /// Same height as a large emotion pill.
  final bool large;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        constraints: BoxConstraints(minHeight: large ? 48 : 0),
        padding: EdgeInsets.symmetric(horizontal: large ? 20 : 17, vertical: large ? 0 : 11),
        decoration: _neutral(t, large ? 28 : 24),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [Text(label, style: sans(15, w: 600, color: t.ink))],
        ),
      ),
    );
  }
}

/// Small non-interactive label; neutral and translucent so it sits well on tinted cards.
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
    final t = Tokens.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
      decoration: BoxDecoration(color: withAlphaF(t.ink, 0.09), borderRadius: BorderRadius.circular(radius)),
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
                border: Border.all(color: withAlphaF(t.ink, 0.3), width: 1),
              ),
            ),
            const SizedBox(width: 6),
          ],
          Text(label, style: sans(12, w: 700, color: t.ink)),
        ],
      ),
    );
  }
}

/// Pastel pill with a text and an optional remove cross.
class RemovablePill extends StatelessWidget {
  const RemovablePill({
    super.key,
    required this.label,
    required this.hue,
    this.leading,
    this.onRemove,
    this.radius = 24,
    this.minHeight = 0,
    this.fontSize = 14,
  });

  final String label;
  final double hue;
  final Widget? leading;
  final VoidCallback? onRemove;
  final double radius;
  final double minHeight;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final tint = Tint.of(context, hue);
    return Container(
      constraints: BoxConstraints(minHeight: minHeight),
      padding: EdgeInsets.fromLTRB(leading != null ? 8 : 14, 5, onRemove != null ? 10 : 14, 5),
      decoration: BoxDecoration(gradient: tint.pastel, borderRadius: BorderRadius.circular(radius)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (leading != null) ...[leading!, const SizedBox(width: 8)],
          Text(label, style: sans(fontSize, w: 700, color: tint.fg)),
          if (onRemove != null) ...[
            const SizedBox(width: 4),
            GestureDetector(
              onTap: onRemove,
              behavior: HitTestBehavior.opaque,
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: Icon(Icons.close_rounded, size: 16, color: withAlphaF(tint.fg, 0.75)),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Emotion as a pastel pill with its shape; read-only when [onRemove] is null.
class EmotionPill extends StatelessWidget {
  const EmotionPill({super.key, required this.emotion, this.onRemove, this.large = false});

  final Emotion emotion;
  final VoidCallback? onRemove;

  /// Taller pill used in editors, level with the large "add" button.
  final bool large;

  @override
  Widget build(BuildContext context) => RemovablePill(
        label: emotion.name,
        hue: emotion.hue,
        leading: EmotionShape(emotion: emotion, size: large ? 34 : 28),
        onRemove: onRemove,
        radius: large ? 28 : 24,
        minHeight: large ? 48 : 0,
        fontSize: large ? 15 : 14,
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
