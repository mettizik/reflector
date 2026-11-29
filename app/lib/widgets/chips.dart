import 'package:flutter/material.dart';

import '../data/emotions.dart';
import '../theme.dart';
import 'emotion_shape.dart';

/// Chip size: regular for text chips, large for chips that carry an emotion shape.
enum ChipSize {
  regular(Dim.chipH),
  large(Dim.chipLargeH);

  const ChipSize(this.height);

  final double height;

  double get radius => height / 2;
  double get shape => this == regular ? Dim.chipShape : Dim.chipLargeShape;
}

/// Common frame of all chips and "add" buttons: one height, one radius, one font.
class ChipFrame extends StatelessWidget {
  const ChipFrame({
    super.key,
    required this.decoration,
    required this.child,
    this.size = ChipSize.regular,
    this.onTap,
    this.padding = const EdgeInsets.symmetric(horizontal: Dim.chipPadH),
  });

  final BoxDecoration decoration;
  final Widget child;
  final ChipSize size;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final frame = Container(
      constraints: BoxConstraints(minHeight: size.height),
      padding: padding,
      decoration: decoration.copyWith(borderRadius: BorderRadius.circular(size.radius)),
      child: Center(widthFactor: 1, heightFactor: 1, child: child),
    );
    return onTap == null ? frame : GestureDetector(onTap: onTap, child: frame);
  }
}

TextStyle chipText(Color color) => sans(Dim.chipFont, w: 600, color: color);

/// Selectable chip: opaque pastel gradient. Without [hue] it is neutral, with [hue] it is tinted.
class PillChip extends StatelessWidget {
  const PillChip({
    super.key,
    required this.label,
    required this.onTap,
    this.on = false,
    this.hue,
    this.size = ChipSize.regular,
  });

  final String label;
  final VoidCallback onTap;
  final bool on;
  final double? hue;
  final ChipSize size;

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
        border: Border.all(color: on ? tint.fg : Colors.transparent),
      );
    } else if (on) {
      fg = t.ink;
      deco = BoxDecoration(
        color: withAlphaF(t.accent, Dim.accentFill),
        border: Border.all(color: withAlphaF(t.accent, Dim.accentEdge)),
      );
    } else {
      fg = t.ink;
      deco = _neutral(t);
    }
    return ChipFrame(
      size: size,
      onTap: onTap,
      decoration: deco,
      child: Text(on && tint != null ? '✓ $label' : label, style: chipText(fg)),
    );
  }
}

BoxDecoration _neutral(Tokens t) => BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [t.soft, Color.lerp(t.soft, t.ink, 0.2)!],
      ),
      border: Border.all(color: t.edge),
    );

/// Neutral chip-sized button for "+ add" actions.
class AddPill extends StatelessWidget {
  const AddPill({super.key, required this.label, required this.onTap, this.size = ChipSize.regular});

  final String label;
  final VoidCallback onTap;
  final ChipSize size;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    return ChipFrame(
      size: size,
      onTap: onTap,
      decoration: _neutral(t),
      child: Text(label, style: chipText(t.ink)),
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
    this.radius = Dim.rBadge,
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

/// Pastel chip with a text and an optional remove cross.
class RemovablePill extends StatelessWidget {
  const RemovablePill({
    super.key,
    required this.label,
    required this.hue,
    this.leading,
    this.onRemove,
    this.onTap,
    this.size = ChipSize.regular,
  });

  final String label;
  final double hue;
  final Widget? leading;
  final VoidCallback? onRemove;
  final VoidCallback? onTap;
  final ChipSize size;

  @override
  Widget build(BuildContext context) {
    final tint = Tint.of(context, hue);
    return ChipFrame(
      size: size,
      onTap: onTap,
      padding: EdgeInsets.fromLTRB(leading != null ? 6 : Dim.chipPadH, 0, onRemove != null ? 8 : Dim.chipPadH, 0),
      decoration: BoxDecoration(gradient: tint.pastel),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (leading != null) ...[leading!, const SizedBox(width: 8)],
          Text(label, style: chipText(tint.fg)),
          if (onRemove != null) ...[
            const SizedBox(width: 2),
            GestureDetector(
              onTap: onRemove,
              behavior: HitTestBehavior.opaque,
              child: Padding(
                padding: const EdgeInsets.all(6),
                child: Icon(Icons.close_rounded, size: 16, color: withAlphaF(tint.fg, 0.75)),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Emotion as a pastel chip with its shape. Read-only when [onRemove] is null;
/// a tap on the chip itself calls [onTap] (replaces the emotion in editors).
class EmotionPill extends StatelessWidget {
  const EmotionPill({
    super.key,
    required this.emotion,
    this.onRemove,
    this.onTap,
    this.size = ChipSize.regular,
  });

  final Emotion emotion;
  final VoidCallback? onRemove;
  final VoidCallback? onTap;
  final ChipSize size;

  @override
  Widget build(BuildContext context) => RemovablePill(
        label: emotion.name,
        hue: emotion.hue,
        leading: EmotionShape(emotion: emotion, size: size.shape),
        onRemove: onRemove,
        onTap: onTap,
        size: size,
      );
}

/// Category chip ("#name").
class TagPill extends StatelessWidget {
  const TagPill({super.key, required this.name, required this.hue, this.onRemove});

  final String name;
  final double hue;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) => RemovablePill(label: '#$name', hue: hue, onRemove: onRemove);
}
