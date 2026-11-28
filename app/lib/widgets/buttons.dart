import 'package:flutter/material.dart';

import '../theme.dart';
import 'glass.dart';

/// Main action: accent-tinted glass pill.
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({super.key, required this.label, required this.onTap});

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    return SizedBox(
      width: double.infinity,
      height: 54,
      child: Glass(
        radius: 27,
        onTap: onTap,
        fill: withAlphaF(t.accent, 0.26),
        borderColor: withAlphaF(t.accent, 0.5),
        child: Center(child: Text(label, style: sans(16, w: 700, color: t.ink))),
      ),
    );
  }
}

/// Secondary action: plain glass pill.
class GhostButton extends StatelessWidget {
  const GhostButton({super.key, required this.label, required this.onTap});

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    return SizedBox(
      height: 50,
      child: Glass(
        radius: 25,
        onTap: onTap,
        padding: const EdgeInsets.symmetric(horizontal: 22),
        child: Center(child: Text(label, style: sans(16, w: 700, color: t.ink))),
      ),
    );
  }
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
    this.size = 42,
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
