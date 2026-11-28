import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';

import '../theme.dart';

/// Keeps the app at phone width when it runs in a desktop browser.
class WebFrame extends StatelessWidget {
  const WebFrame({super.key, required this.child, this.maxWidth = 440});

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    if (!kIsWeb) return child;
    final t = Tokens.of(context);
    return ColoredBox(
      color: t.line,
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: LayoutBuilder(
            builder: (context, box) => MediaQuery(
              data: MediaQuery.of(context).copyWith(size: box.biggest),
              child: ClipRect(child: child),
            ),
          ),
        ),
      ),
    );
  }
}
