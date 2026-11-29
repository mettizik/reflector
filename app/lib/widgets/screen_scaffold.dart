import 'package:flutter/material.dart';

import '../theme.dart';
import 'buttons.dart';
import 'glass.dart';

/// Inner screen: the header and the footer button float over the body, which scrolls beneath them.
class FlowScaffold extends StatelessWidget {
  const FlowScaffold({
    super.key,
    required this.onBack,
    required this.children,
    this.lava = const [],
    this.actions = const [],
    this.center,
    this.fab,
    this.onSwipe,
  });

  final VoidCallback onBack;
  final List<Widget> children;

  /// Colours of the drifting background field.
  final List<Color> lava;

  /// Buttons at the right end of the header.
  final List<Widget> actions;

  /// Optional widget in the middle of the header (progress dots).
  final Widget? center;

  /// Floating button in the lower-right corner.
  final Widget? fab;

  /// Called with 1 for a swipe to the left (forward) and -1 for a swipe to the right (back).
  final void Function(int direction)? onSwipe;

  @override
  Widget build(BuildContext context) {
    final pad = MediaQuery.paddingOf(context);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) onBack();
      },
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: Backdrop(
          lava: lava,
          child: Stack(
            children: [
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onHorizontalDragEnd: onSwipe == null
                      ? null
                      : (d) {
                          final v = d.primaryVelocity ?? 0;
                          if (v < -350) onSwipe!(1);
                          if (v > 350) onSwipe!(-1);
                        },
                  child: SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(20, pad.top + 76, 20, pad.bottom + 130),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children),
                  ),
                ),
              ),
              Positioned(
                left: 14,
                right: 14,
                top: pad.top + 12,
                child: Row(
                  children: [
                    BackCircle(onTap: onBack),
                    const SizedBox(width: 10),
                    if (center != null) center!,
                    const Spacer(),
                    for (var i = 0; i < actions.length; i++) ...[
                      if (i > 0) const SizedBox(width: 8),
                      actions[i],
                    ],
                  ],
                ),
              ),
              if (fab != null) Positioned(right: 20, bottom: pad.bottom + 22, child: fab!),
            ],
          ),
        ),
      ),
    );
  }
}

/// Section label above a group of chips or fields.
class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(0, 20, 0, 10),
        child: Text(text, style: sans(15, w: 700)),
      );
}

/// Situation text shown as a quote.
class QuoteBox extends StatelessWidget {
  const QuoteBox(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      decoration: BoxDecoration(
        color: t.fill,
        borderRadius: BorderRadius.circular(Dim.rInner),
        border: Border(left: BorderSide(color: t.line, width: 3)),
      ),
      child: Text(text, style: serif(16, w: 400, height: 1.45)),
    );
  }
}

/// Progress dots in the header of the creation flow.
class StageDots extends StatelessWidget {
  const StageDots({super.key, required this.active, this.count = 3});

  final int active;
  final int count;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    return Glass(
      radius: Dim.rInner,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < count; i++)
            Container(
              width: 8,
              height: 8,
              margin: EdgeInsets.only(left: i == 0 ? 0 : 7),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: i <= active ? t.accent : t.line,
              ),
            ),
        ],
      ),
    );
  }
}
