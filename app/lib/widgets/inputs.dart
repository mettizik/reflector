import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../theme.dart';
import 'glass.dart';

/// Translucent glass text input (multi-line by default).
class SoftField extends StatelessWidget {
  static const double _font = 16;
  static const double _lineHeight = 1.45;

  /// Vertical padding that makes a single-line field as tall as a regular button.
  static const double _padV = (Dim.fieldH - _font * _lineHeight) / 2;

  const SoftField({
    super.key,
    required this.initial,
    required this.onChanged,
    this.hint,
    this.minLines = 3,
    this.maxLines = 8,
    this.maxLength,
    this.autofocus = false,
  });

  final String initial;
  final ValueChanged<String> onChanged;
  final String? hint;
  final int minLines;
  final int maxLines;
  final int? maxLength;
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    OutlineInputBorder border(Color c, double w) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(Dim.rInner),
          borderSide: BorderSide(color: c, width: w),
        );
    return ClipRRect(
      borderRadius: BorderRadius.circular(Dim.rInner),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: kBlur, sigmaY: kBlur),
        child: TextFormField(
          initialValue: initial,
          onChanged: onChanged,
          autofocus: autofocus,
          minLines: minLines,
          maxLines: maxLines,
          maxLength: maxLength,
          cursorColor: t.accent,
          style: sans(_font, height: _lineHeight, color: t.ink),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: sans(_font, color: t.muted, height: _lineHeight),
            counterText: '',
            filled: true,
            fillColor: t.fill,
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: _padV),
            border: border(t.edge, 1),
            enabledBorder: border(t.edge, 1),
            focusedBorder: border(t.accent, 1.5),
          ),
        ),
      ),
    );
  }
}

/// Single-line variant of [SoftField].
class LineField extends StatelessWidget {
  const LineField({
    super.key,
    required this.initial,
    required this.onChanged,
    this.hint,
    this.maxLength = 40,
    this.autofocus = false,
  });

  final String initial;
  final ValueChanged<String> onChanged;
  final String? hint;
  final int maxLength;
  final bool autofocus;

  @override
  Widget build(BuildContext context) => SoftField(
        initial: initial,
        onChanged: onChanged,
        hint: hint,
        minLines: 1,
        maxLines: 1,
        maxLength: maxLength,
        autofocus: autofocus,
      );
}

/// Asks for a single line of text; returns null when cancelled or empty.
Future<String?> askLine(
  BuildContext context, {
  required String title,
  required String hint,
  String initial = '',
  String action = 'Додати',
}) {
  return showDialog<String>(
    context: context,
    builder: (_) => _LineDialog(title: title, hint: hint, initial: initial, action: action),
  );
}

class _LineDialog extends StatefulWidget {
  const _LineDialog({
    required this.title,
    required this.hint,
    required this.initial,
    required this.action,
  });

  final String title;
  final String hint;
  final String initial;
  final String action;

  @override
  State<_LineDialog> createState() => _LineDialogState();
}

class _LineDialogState extends State<_LineDialog> {
  late String _value = widget.initial;

  void _submit() => Navigator.pop(context, _value.trim().isEmpty ? null : _value.trim());

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    return AlertDialog(
      backgroundColor: t.surf,
      title: Text(widget.title, style: serif(20)),
      content: LineField(
        initial: widget.initial,
        hint: widget.hint,
        maxLength: 30,
        autofocus: true,
        onChanged: (v) => _value = v,
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Скасувати')),
        TextButton(onPressed: _submit, child: Text(widget.action)),
      ],
    );
  }
}

/// Yes/no confirmation dialog.
Future<bool> confirm(BuildContext context, String question, {String yes = 'Видалити'}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (_) => AlertDialog(
      backgroundColor: Tokens.of(context).surf,
      title: Text(question, style: serif(20)),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Скасувати')),
        TextButton(onPressed: () => Navigator.pop(context, true), child: Text(yes)),
      ],
    ),
  );
  return r ?? false;
}
