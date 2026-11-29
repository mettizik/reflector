import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../theme.dart';

const double kBlur = 12;

/// Frosted container: blurred backdrop, translucent fill and a hairline edge.
class Glass extends StatelessWidget {
  const Glass({
    super.key,
    required this.child,
    this.radius = Dim.rInner,
    this.padding,
    this.fill,
    this.gradient,
    this.onTap,
    this.borderColor,
    this.blur = kBlur,
  });

  final Widget child;
  final double radius;
  final EdgeInsetsGeometry? padding;
  final Color? fill;
  final Gradient? gradient;
  final VoidCallback? onTap;
  final Color? borderColor;
  final double blur;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    final shape = BorderRadius.circular(radius);
    Widget body = ClipRRect(
      borderRadius: shape,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            color: gradient == null ? (fill ?? t.fill) : null,
            gradient: gradient,
            borderRadius: shape,
            border: Border.all(color: borderColor ?? t.edge),
          ),
          child: child,
        ),
      ),
    );
    if (onTap != null) {
      body = GestureDetector(behavior: HitTestBehavior.opaque, onTap: onTap, child: body);
    }
    return body;
  }
}

/// Round glass button with an icon. [tinted] marks the active one.
class GlassCircle extends StatelessWidget {
  const GlassCircle({
    super.key,
    required this.icon,
    required this.onTap,
    required this.semanticLabel,
    this.size = Dim.iconButton,
    this.tinted = false,
  });

  final IconData icon;
  final VoidCallback onTap;
  final String semanticLabel;
  final double size;
  final bool tinted;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    return Semantics(
      button: true,
      label: semanticLabel,
      child: SizedBox(
        width: size,
        height: size,
        child: Glass(
          radius: size / 2,
          onTap: onTap,
          fill: tinted ? withAlphaF(t.accent, Dim.accentFill) : null,
          borderColor: tinted ? withAlphaF(t.accent, Dim.accentEdge) : null,
          child: Center(child: Icon(icon, size: size * 0.45, color: t.ink)),
        ),
      ),
    );
  }
}

/// Large round glass button in the lower-right corner: next arrow, confirm check or a custom [icon].
/// An untinted one ([tinted] false) is a transparent secondary action such as "edit".
class Fab extends StatelessWidget {
  const Fab({
    super.key,
    required this.onTap,
    this.done = false,
    this.icon,
    this.tinted = true,
    this.semanticLabel,
  });

  final VoidCallback onTap;
  final bool done;
  final IconData? icon;
  final bool tinted;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    return Semantics(
      button: true,
      label: semanticLabel ?? (done ? 'Готово' : 'Далі'),
      child: SizedBox(
        width: Dim.fab,
        height: Dim.fab,
        child: Glass(
          radius: Dim.fab / 2,
          onTap: onTap,
          fill: tinted ? withAlphaF(t.accent, Dim.accentFill) : null,
          borderColor: tinted ? withAlphaF(t.accent, Dim.accentEdge) : null,
          child: Center(
            child: Icon(
              icon ?? (done ? Icons.check_rounded : Icons.arrow_forward_rounded),
              size: 28,
              color: t.ink,
            ),
          ),
        ),
      ),
    );
  }
}

OverlayEntry? _helpEntry;

void closeHelp() {
  _helpEntry?.remove();
  _helpEntry = null;
}

/// Shows a short explanation under the widget of [anchor]; a tap anywhere closes it.
void showHelp(BuildContext anchor, String text) {
  closeHelp();
  final box = anchor.findRenderObject() as RenderBox?;
  final overlay = Overlay.of(anchor);
  final overlayBox = overlay.context.findRenderObject() as RenderBox?;
  if (box == null || overlayBox == null) return;
  final pos = box.localToGlobal(Offset.zero, ancestor: overlayBox);
  final right = math.max(12.0, overlayBox.size.width - (pos.dx + box.size.width));
  final width = math.min(300.0, overlayBox.size.width - 24);
  _helpEntry = OverlayEntry(
    builder: (context) {
      final t = Tokens.of(context);
      return Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: closeHelp),
          ),
          Positioned(
            top: pos.dy + box.size.height + 8,
            right: right,
            width: width,
            child: Material(
              color: Colors.transparent,
              child: Glass(
                radius: Dim.rInner,
                blur: 18,
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                fill: withAlphaF(t.surf, 0.88),
                child: Text(text, style: sans(14, height: 1.5, color: t.ink)),
              ),
            ),
          ),
        ],
      );
    },
  );
  overlay.insert(_helpEntry!);
}

/// Small round "?" button that explains a block or a screen.
class HelpButton extends StatelessWidget {
  const HelpButton({super.key, required this.text, this.size = Dim.iconButton});

  final String text;
  final double size;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    return Builder(
      builder: (btn) => Semantics(
        button: true,
        label: 'Довідка',
        child: SizedBox(
          width: size,
          height: size,
          child: Glass(
            radius: size / 2,
            onTap: () => showHelp(btn, text),
            child: Center(child: Text('?', style: sans(size * 0.43, w: 700, color: t.ink))),
          ),
        ),
      ),
    );
  }
}

/// App background: warm glows and an optional drifting colour field.
class Backdrop extends StatelessWidget {
  const Backdrop({super.key, required this.child, this.lava = const []});

  final Widget child;

  /// Colours of the drifting field (empty = none).
  final List<Color> lava;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    return Stack(
      children: [
        Positioned.fill(child: ColoredBox(color: t.bg)),
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: const Alignment(-0.9, -1.05),
                radius: 0.95,
                colors: [t.glow1, withAlphaF(t.glow1, 0)],
              ),
            ),
          ),
        ),
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: const Alignment(1, 1.05),
                radius: 0.85,
                colors: [t.glow2, withAlphaF(t.glow2, 0)],
              ),
            ),
          ),
        ),
        if (lava.isNotEmpty) Positioned.fill(child: IgnorePointer(child: LavaField(colors: lava))),
        Positioned.fill(child: child),
      ],
    );
  }
}

/// Soft blobs of the given colours wandering on sums of sines, like a lava lamp.
/// The clock is global, so the motion continues unbroken from screen to screen.
class LavaField extends StatefulWidget {
  const LavaField({super.key, required this.colors});

  final List<Color> colors;

  @override
  State<LavaField> createState() => _LavaFieldState();
}

class _LavaFieldState extends State<LavaField> with SingleTickerProviderStateMixin {
  static final Stopwatch _clock = Stopwatch()..start();

  late final AnimationController _ticker =
      AnimationController(vsync: this, duration: const Duration(hours: 1));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _ticker.stop();
    } else if (!_ticker.isAnimating) {
      _ticker.repeat();
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    return CustomPaint(
      painter: _LavaPainter(
        colors: [for (final c in widget.colors) Color.lerp(t.bg, c, 0.6)!],
        alpha: t.aura,
        clock: _clock,
        repaint: _ticker,
      ),
    );
  }
}

class _Blob {
  const _Blob(this.size, this.cx, this.cy, this.ax, this.ay, this.fx, this.fy, this.fs, this.px, this.py);

  final double size, cx, cy, ax, ay, fx, fy, fs, px, py;
}

const List<_Blob> _blobs = [
  _Blob(0.9, 0.25, 0.20, 0.28, 0.22, 0.23, 0.19, 0.33, 0.4, 1.9),
  _Blob(1.0, 0.75, 0.45, 0.30, 0.26, 0.31, 0.27, 0.29, 2.7, 0.6),
  _Blob(0.8, 0.30, 0.75, 0.25, 0.30, 0.36, 0.21, 0.40, 4.1, 3.3),
  _Blob(1.05, 0.80, 0.85, 0.22, 0.20, 0.20, 0.33, 0.31, 5.2, 4.4),
  _Blob(0.75, 0.50, 0.50, 0.33, 0.28, 0.27, 0.38, 0.37, 1.2, 5.5),
];

class _LavaPainter extends CustomPainter {
  _LavaPainter({required this.colors, required this.alpha, required this.clock, required Listenable repaint})
      : super(repaint: repaint);

  final List<Color> colors;
  final double alpha;
  final Stopwatch clock;

  @override
  void paint(Canvas canvas, Size size) {
    final sec = clock.elapsedMilliseconds / 1000;
    for (var i = 0; i < _blobs.length; i++) {
      final b = _blobs[i];
      final x = b.cx * size.width +
          math.sin(sec * b.fx + b.px) * b.ax * size.width +
          math.sin(sec * b.fx * 2.3 + b.py) * b.ax * 0.3 * size.width;
      final y = b.cy * size.height +
          math.cos(sec * b.fy + b.py) * b.ay * size.height +
          math.cos(sec * b.fy * 1.9 + b.px) * b.ay * 0.3 * size.height;
      final r = b.size * size.width / 2 * (1 + 0.18 * math.sin(sec * b.fs + b.px)) * 1.25;
      final c = colors[i % colors.length];
      final shader = RadialGradient(
        colors: [withAlphaF(c, alpha), withAlphaF(c, alpha * 0.65), withAlphaF(c, 0)],
        stops: const [0, 0.5, 1],
      ).createShader(Rect.fromCircle(center: Offset(x, y), radius: r));
      canvas.drawCircle(Offset(x, y), r, Paint()..shader = shader);
    }
  }

  @override
  bool shouldRepaint(_LavaPainter old) => old.colors != colors || old.alpha != alpha;
}
