import 'package:flutter/material.dart';

import '../theme.dart';
import 'glass.dart';

/// Button height: regular matches inputs, small matches chips.
enum ButtonSize {
  regular(Dim.buttonH),
  small(Dim.buttonSmallH);

  const ButtonSize(this.height);

  final double height;
}

/// Pill-shaped text button shared by all button kinds; [fill] and [border] pick the kind.
class _PillButton extends StatelessWidget {
  const _PillButton({
    required this.label,
    required this.onTap,
    required this.size,
    this.fill,
    this.border,
    this.color,
    this.expand = false,
    this.glass = true,
    this.leading,
  });

  final String label;
  final VoidCallback? onTap;
  final ButtonSize size;
  final Color? fill;
  final Color? border;
  final Color? color;
  final bool expand;
  final bool glass;
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    final enabled = onTap != null;
    final text = Text(
      label,
      style: sans(
        Dim.buttonFont,
        w: 700,
        color: enabled ? (color ?? t.ink) : withAlphaF(t.muted, Dim.disabledText),
      ),
    );
    final Widget content = leading == null
        ? text
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              enabled ? leading! : Opacity(opacity: Dim.disabledText, child: leading),
              const SizedBox(width: 8),
              text,
            ],
          );
    final radius = size.height / 2;
    final Widget body = glass
        ? Glass(
            radius: radius,
            onTap: onTap,
            fill: enabled ? fill : withAlphaF(t.ink, Dim.disabledFill),
            borderColor: enabled ? border : withAlphaF(t.ink, Dim.disabledEdge),
            padding: const EdgeInsets.symmetric(horizontal: Dim.chipPadH + 6),
            child: Center(widthFactor: expand ? null : 1, child: content),
          )
        : GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: Dim.chipPadH),
              child: Center(widthFactor: 1, child: text),
            ),
          );
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      child: SizedBox(
        height: size.height,
        width: expand ? double.infinity : null,
        child: body,
      ),
    );
  }
}

/// Main action: accent-tinted glass pill.
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onTap,
    this.size = ButtonSize.regular,
    this.expand = true,
  });

  final String label;
  final VoidCallback? onTap;
  final ButtonSize size;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    return _PillButton(
      label: label,
      onTap: onTap,
      size: size,
      expand: expand,
      fill: withAlphaF(t.accent, Dim.accentFill),
      border: withAlphaF(t.accent, Dim.accentEdge),
    );
  }
}

/// Secondary action: plain glass pill.
class SecondaryButton extends StatelessWidget {
  const SecondaryButton({
    super.key,
    required this.label,
    required this.onTap,
    this.size = ButtonSize.regular,
    this.expand = false,
    this.leading,
  });

  final String label;
  final VoidCallback? onTap;
  final ButtonSize size;
  final bool expand;

  /// Small mark shown before the label.
  final Widget? leading;

  @override
  Widget build(BuildContext context) =>
      _PillButton(label: label, onTap: onTap, size: size, expand: expand, leading: leading);
}

/// Transparent action without a fill or an edge, text in the accent colour.
class GhostButton extends StatelessWidget {
  const GhostButton({super.key, required this.label, required this.onTap, this.size = ButtonSize.small});

  final String label;
  final VoidCallback? onTap;
  final ButtonSize size;

  @override
  Widget build(BuildContext context) => _PillButton(
        label: label,
        onTap: onTap,
        size: size,
        glass: false,
        color: Tokens.of(context).accent,
      );
}

class QuietLink extends StatelessWidget {
  const QuietLink({super.key, required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    return TextButton(
      onPressed: onTap,
      child: Text(
        label,
        style: sans(14, w: 600, color: t.muted).copyWith(
          decoration: TextDecoration.underline,
          decorationColor: t.muted,
        ),
      ),
    );
  }
}

class RoundIconButton extends StatelessWidget {
  const RoundIconButton({
    super.key,
    required this.icon,
    required this.onTap,
    required this.semanticLabel,
    this.size = Dim.iconButton,
  });

  final IconData icon;
  final VoidCallback onTap;
  final String semanticLabel;
  final double size;

  @override
  Widget build(BuildContext context) =>
      GlassCircle(icon: icon, onTap: onTap, semanticLabel: semanticLabel, size: size);
}

class BackCircle extends StatelessWidget {
  const BackCircle({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => RoundIconButton(
        icon: Icons.arrow_back_ios_new_rounded,
        onTap: onTap,
        semanticLabel: 'Назад',
      );
}
