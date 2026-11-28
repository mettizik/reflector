import 'package:flutter/material.dart';

import '../data/custom_emotions.dart';
import '../data/emotions.dart';
import '../data/palette.dart';
import '../theme.dart';
import '../widgets/glass.dart';
import '../widgets/inputs.dart';
import '../widgets/screen_scaffold.dart';

/// Adds an emotion of the user to the shared pool. Pops with the new [Emotion] or null.
class AddEmotionScreen extends StatefulWidget {
  const AddEmotionScreen({super.key});

  @override
  State<AddEmotionScreen> createState() => _AddEmotionScreenState();
}

class _Quadrant {
  const _Quadrant(this.label, this.vSign, this.eSign);

  final String label;
  final int vSign;
  final int eSign;
}

const List<_Quadrant> _quadrants = [
  _Quadrant('Багато енергії, неприємно', -1, 1),
  _Quadrant('Багато енергії, приємно', 1, 1),
  _Quadrant('Мало енергії, неприємно', -1, -1),
  _Quadrant('Мало енергії, приємно', 1, -1),
];

class _AddEmotionScreenState extends State<AddEmotionScreen> {
  String _name = '';
  String _def = '';
  _Quadrant? _quadrant;
  String _error = '';

  Future<void> _add() async {
    final name = _name.trim().replaceAll(RegExp(r'\s+'), ' ');
    final q = _quadrant;
    if (name.isEmpty) return setState(() => _error = 'Введи назву.');
    if (q == null) return setState(() => _error = 'Обери квадрант.');
    if (CustomEmotions.exists(name)) return setState(() => _error = 'Така емоція вже є.');
    final navigator = Navigator.of(context);
    final e = await CustomEmotions.add(name: name, def: _def.trim(), vSign: q.vSign, eSign: q.eSign);
    navigator.pop(e);
  }

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    return FlowScaffold(
      onBack: () => Navigator.pop(context),
      fab: Fab(done: true, onTap: _add),
      children: [
        LineField(initial: '', hint: 'Назва', maxLength: 24, autofocus: true, onChanged: (v) => _name = v),
        const SizedBox(height: 12),
        LineField(
          initial: '',
          hint: 'Опиши це відчуття (необов’язково)',
          maxLength: 140,
          onChanged: (v) => _def = v,
        ),
        const SizedBox(height: 20),
        Text('Обери квадрант', style: sans(14, color: t.muted)),
        const SizedBox(height: 12),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          children: [for (final q in _quadrants) _circle(t, q)],
        ),
        const SizedBox(height: 14),
        SizedBox(height: 20, child: Text(_error, style: sans(14, color: t.muted))),
      ],
    );
  }

  Widget _circle(Tokens t, _Quadrant q) {
    final color = emotionColor(q.vSign * 0.6, q.eSign * 0.6);
    final on = identical(_quadrant, q);
    final fg = on ? Palette.textOn(color) : Color.lerp(t.ink, color, t.namePct)!;
    return GestureDetector(
      onTap: () => setState(() {
        _quadrant = q;
        _error = '';
      }),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 22),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: on ? color : Colors.transparent,
          border: Border.all(color: color, width: 1.5),
        ),
        alignment: Alignment.center,
        child: Text(q.label, textAlign: TextAlign.center, style: sans(15, w: 700, color: fg, height: 1.3)),
      ),
    );
  }
}
