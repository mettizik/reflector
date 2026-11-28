import 'package:flutter/material.dart';

import '../theme.dart';
import 'buttons.dart';

/// Standard inner screen: back button with the title next to it, scrolling body, pinned footer.
class ScreenScaffold extends StatelessWidget {
  const ScreenScaffold({
    super.key,
    required this.title,
    required this.onBack,
    required this.children,
    this.badge,
    this.trailing,
    this.footer,
  });

  final String title;
  final VoidCallback onBack;
  final List<Widget> children;

  /// Small label next to the title, e.g. the edit mode marker.
  final String? badge;
  final Widget? trailing;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) onBack();
      },
      child: Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: Row(
                  children: [
                    BackCircle(onTap: onBack),
                    const SizedBox(width: 14),
                    Flexible(
                      child: Text(title, style: serif(22, height: 1.2), maxLines: 2),
                    ),
                    if (badge != null) ...[
                      const SizedBox(width: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: t.accent, width: 1.5),
                        ),
                        child: Text(badge!, style: sans(12, w: 700, color: t.accent)),
                      ),
                    ],
                    const Spacer(),
                    if (trailing != null) trailing!,
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(22, 8, 22, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: children,
                  ),
                ),
              ),
              if (footer != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(22, 6, 22, 16),
                  child: footer,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Muted explanatory paragraph.
class HelpText extends StatelessWidget {
  const HelpText(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Text(text, style: serif(16, w: 400, color: Tokens.of(context).muted, height: 1.5)),
      );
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
        color: t.soft,
        borderRadius: BorderRadius.circular(18),
        border: Border(left: BorderSide(color: t.accent, width: 4)),
      ),
      child: Text(text, style: serif(16, w: 400, height: 1.45)),
    );
  }
}
