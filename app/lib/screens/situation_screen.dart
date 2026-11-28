import 'package:flutter/material.dart';

import '../data/modules.dart';
import '../models/record.dart';
import '../services/diary_store.dart';
import '../services/record_commit.dart';
import '../theme.dart';
import '../widgets/buttons.dart';
import '../widgets/chips.dart';
import '../widgets/inputs.dart';
import '../widgets/screen_scaffold.dart';
import 'attr_screen.dart';
import 'emotion_picker.dart';
import 'emotions_edit_screen.dart';
import 'module_screen.dart';

/// Situation entry: text, categories, "return later" flag and optional modules.
class SituationScreen extends StatefulWidget {
  const SituationScreen({super.key, required this.store, required this.record});

  final DiaryStore store;
  final Record record;

  @override
  State<SituationScreen> createState() => _SituationScreenState();
}

class _SituationScreenState extends State<SituationScreen> {
  Record get _r => widget.record;
  bool get _editing => _r.id != null;

  bool _tagOpen = false;
  String _tagInput = '';
  int _tagFieldGen = 0;

  Future<void> _leave() async {
    final navigator = Navigator.of(context);
    await commitRecord(widget.store, _r);
    navigator.pop();
  }

  Future<void> _delete() async {
    final navigator = Navigator.of(context);
    if (!await confirm(context, 'Видалити ситуацію?')) return;
    await widget.store.delete(_r);
    navigator.pop();
  }

  void _next() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => AttrScreen(store: widget.store, record: _r)),
    );
  }

  Future<void> _addTag(String raw) async {
    final value = raw.trim();
    if (value.isEmpty) return;
    final stored = await widget.store.addCategory(value);
    if (!mounted) return;
    setState(() {
      if (!_r.tags.contains(stored)) _r.tags.add(stored);
      _tagOpen = false;
      _tagInput = '';
      _tagFieldGen++;
    });
  }

  Future<void> _pickEmotion() async {
    final picked = await pickEmotion(context, pickedIds: {for (final x in _r.emotions) x.emotionId});
    if (picked != null) setState(() => _r.emotions.add(EmotionRef.of(picked)));
  }

  Future<void> _editEmotions() async {
    final result = await Navigator.of(context).push<List<EmotionRef>>(
      MaterialPageRoute(builder: (_) => EmotionsEditScreen(emotions: _r.emotions)),
    );
    if (result != null) setState(() => _r.emotions = result);
  }

  Future<void> _openModule(ModuleDef m) async {
    final result = await Navigator.of(context).push<ModuleData>(
      MaterialPageRoute(builder: (_) => ModuleScreen(module: m, record: _r)),
    );
    if (result == null) return;
    setState(() {
      if (result.isEmpty) {
        _r.modules.remove(m.key);
      } else {
        _r.modules[m.key] = result;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return ScreenScaffold(
      title: 'Що сталося?',
      badge: _editing ? 'Редагування' : null,
      onBack: _leave,
      trailing: _editing ? QuietLink(label: 'Видалити', onTap: _delete) : null,
      footer: PrimaryButton(label: 'Далі', onTap: _next),
      children: [
        const HelpText('Коротко опиши ситуацію, яку хочеться зафіксувати.'),
        SoftField(
          initial: _r.title,
          hint: 'Опиши своїми словами',
          onChanged: (v) => _r.title = v,
        ),
        const SizedBox(height: 14),
        _tags(),
        const SizedBox(height: 14),
        _workCheck(),
        const SectionLabel('Що зафіксувати? Усе необов’язково.'),
        _emotionsCard(),
        for (final m in kModules) _moduleCard(m),
      ],
    );
  }

  Widget _tags() {
    final t = Tokens.of(context);
    final free = [for (final c in widget.store.categories) if (!_r.tags.contains(c)) c];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final tag in _r.tags)
              TagPill(
                name: tag,
                hue: tagHue(tag),
                onRemove: () => setState(() => _r.tags.remove(tag)),
              ),
            AddPill(label: '＋ Категорія', onTap: () => setState(() => _tagOpen = !_tagOpen)),
          ],
        ),
        if (_tagOpen)
          Container(
            margin: const EdgeInsets.only(top: 12),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: t.surf,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: t.line, width: 1.5),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (free.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final c in free)
                          PillChip(
                            label: '#$c',
                            hue: tagHue(c),
                            onTap: () => setState(() {
                              _r.tags.add(c);
                              _tagOpen = false;
                            }),
                          ),
                      ],
                    ),
                  ),
                Row(
                  children: [
                    Expanded(
                      child: LineField(
                        key: ValueKey('tag$_tagFieldGen'),
                        initial: '',
                        hint: 'Нова категорія',
                        maxLength: 30,
                        onChanged: (v) => _tagInput = v,
                      ),
                    ),
                    TextButton(
                      onPressed: () => _addTag(_tagInput),
                      child: const Text('Додати'),
                    ),
                  ],
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _workCheck() {
    final t = Tokens.of(context);
    return GestureDetector(
      onTap: () => setState(() => _r.work = !_r.work),
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 10, 16, 10),
        decoration: BoxDecoration(color: t.soft, borderRadius: BorderRadius.circular(18)),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Checkbox(
              value: _r.work,
              onChanged: (v) => setState(() => _r.work = v ?? false),
              activeColor: t.accent,
              checkColor: t.onAccent,
              side: BorderSide(color: t.muted, width: 2),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
            ),
            const SizedBox(width: 4),
            Expanded(
              child: Text(
                'Хочу повернутися до цієї ситуації пізніше й розібрати її докладніше.',
                style: sans(15, height: 1.45),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _card({
    required double hue,
    required String title,
    required String description,
    required bool filled,
    VoidCallback? onTap,
    Widget? extra,
  }) {
    final t = Tokens.of(context);
    final tint = Tint.of(context, hue);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: t.surf,
        borderRadius: BorderRadius.circular(22),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(width: 6, color: tint.bar),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 14, 16, 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(child: Text(title, style: sans(16, w: 700))),
                            if (filled) Text('Змінити', style: sans(13, w: 700, color: t.accent)),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(description, style: sans(13, color: t.muted, height: 1.4)),
                        if (extra != null) ...[const SizedBox(height: 10), extra],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _emotionsCard() {
    final filled = _r.emotions.isNotEmpty;
    return _card(
      hue: kEmotionHue,
      title: 'Емоції',
      description: kEmotionDescription,
      filled: filled,
      onTap: filled ? _editEmotions : null,
      extra: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final ref in _r.emotions)
            if (ref.emotion != null) EmotionPill(emotion: ref.emotion!),
          if (!filled) AddPill(label: '＋ додати емоцію', onTap: _pickEmotion),
        ],
      ),
    );
  }

  Widget _moduleCard(ModuleDef m) {
    final data = _r.modules[m.key];
    final summary = data == null ? '' : moduleSummary(m, data);
    return _card(
      hue: m.hue,
      title: m.title,
      description: m.description,
      filled: data != null,
      onTap: () => _openModule(m),
      extra: summary.isEmpty ? null : Text(summary, style: sans(14, w: 600, height: 1.4)),
    );
  }
}
