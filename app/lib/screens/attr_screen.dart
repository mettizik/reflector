import 'package:flutter/material.dart';

import '../data/modules.dart';
import '../models/record.dart';
import '../services/diary_store.dart';
import '../services/record_commit.dart';
import '../theme.dart';
import '../util.dart';
import '../widgets/buttons.dart';
import '../widgets/chips.dart';
import '../widgets/inputs.dart';
import '../widgets/screen_scaffold.dart';
import 'emotion_picker.dart';

/// Last step: time and optional details. Saving returns to the first screen.
class AttrScreen extends StatefulWidget {
  const AttrScreen({super.key, required this.store, required this.record});

  final DiaryStore store;
  final Record record;

  @override
  State<AttrScreen> createState() => _AttrScreenState();
}

class _AttrScreenState extends State<AttrScreen> {
  Record get _r => widget.record;
  bool get _editing => _r.id != null;

  Future<void> _save() async {
    final navigator = Navigator.of(context);
    await commitRecord(widget.store, _r);
    navigator.popUntil((route) => route.isFirst);
  }

  /// Back from an emotion record saves it, like a normal exit from a standalone entry.
  Future<void> _back() async {
    if (_r.isEmotionOnly) {
      await _save();
    } else if (mounted) {
      Navigator.pop(context);
    }
  }

  Future<void> _delete() async {
    final navigator = Navigator.of(context);
    if (!await confirm(context, 'Видалити запис?')) return;
    await widget.store.delete(_r);
    navigator.popUntil((route) => route.isFirst);
  }

  Future<void> _pickTime() async {
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: _r.ts.hour, minute: _r.ts.minute),
      builder: (c, child) => MediaQuery(
        data: MediaQuery.of(c).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (t == null) return;
    setState(() => _r.ts = DateTime(_r.ts.year, _r.ts.month, _r.ts.day, t.hour, t.minute));
  }

  Future<void> _addEmotion() async {
    final picked = await pickEmotion(context, pickedIds: {for (final x in _r.emotions) x.emotionId});
    if (picked != null) setState(() => _r.emotions.add(EmotionRef.of(picked)));
  }

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    return ScreenScaffold(
      title: _r.isEmotionOnly ? 'Емоція' : 'Кілька деталей',
      badge: _editing ? 'Редагування' : null,
      onBack: _back,
      trailing: _editing && _r.isEmotionOnly
          ? QuietLink(label: 'Видалити', onTap: _delete)
          : null,
      footer: PrimaryButton(label: 'Зберегти', onTap: _save),
      children: [
        if (_r.isEmotionOnly) ...[
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (var i = 0; i < _r.emotions.length; i++)
                if (_r.emotions[i].emotion != null)
                  EmotionPill(
                    emotion: _r.emotions[i].emotion!,
                    onRemove: () => setState(() => _r.emotions.removeAt(i)),
                  ),
              if (_r.emotions.length < kMaxEmotions)
                AddPill(label: '＋ додати емоцію', onTap: _addEmotion),
            ],
          ),
          const SizedBox(height: 14),
        ],
        const HelpText('Деталі необов’язкові.'),
        Row(
          children: [
            Expanded(child: Text('Коли це було?', style: sans(15, w: 700))),
            GestureDetector(
              onTap: _pickTime,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: BoxDecoration(
                  color: t.soft,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(hm(_r.ts.hour, _r.ts.minute), style: sans(18, w: 700)),
              ),
            ),
          ],
        ),
        for (final g in kAttrGroups) _group(g),
      ],
    );
  }

  Widget _group(AttrGroup g) {
    final sel = _r.attrs.putIfAbsent(g.key, () => <String>[]);
    final options = [...g.options, ...sel.where((x) => !g.options.contains(x))];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionLabel(g.question),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final o in options)
              PillChip(
                label: o,
                hue: g.hue,
                on: sel.contains(o),
                onTap: () => setState(() => sel.contains(o) ? sel.remove(o) : sel.add(o)),
              ),
            AddPill(
              label: '＋ своє',
              onTap: () async {
                final v = await askLine(context, title: 'Своє слово', hint: 'Своє слово');
                if (v != null && !sel.contains(v)) setState(() => sel.add(v));
              },
            ),
          ],
        ),
      ],
    );
  }
}
