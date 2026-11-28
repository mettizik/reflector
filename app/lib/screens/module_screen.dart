import 'package:flutter/material.dart';

import '../data/modules.dart';
import '../models/record.dart';
import '../theme.dart';
import '../widgets/buttons.dart';
import '../widgets/chips.dart';
import '../widgets/inputs.dart';
import '../widgets/screen_scaffold.dart';
import 'emotion_picker.dart';

/// Cleans empty values; returns an empty map when nothing is filled.
ModuleData cleanModuleData(ModuleDef m, ModuleData draft) {
  final out = <String, Map<String, String>>{};
  for (final p in m.parts) {
    final clean = <String, String>{
      for (final e in (draft[p.key] ?? const <String, String>{}).entries)
        if (e.value.trim().isNotEmpty) e.key: e.value,
    };
    if (clean.isNotEmpty) out[p.key] = clean;
  }
  return out;
}

/// One-line summary of the filled module used on the situation screen.
String moduleSummary(ModuleDef m, ModuleData data) {
  final bits = <String>[];
  for (final p in m.parts) {
    final v = data[p.key];
    if (v == null) continue;
    final text = v['state'] ?? v.entries.firstWhere((e) => e.key != 'detail', orElse: () => const MapEntry('', '')).value;
    if (text.isNotEmpty) bits.add(text);
  }
  return bits.join(' · ');
}

/// Fills one module. Pops with the cleaned data (empty = module cleared) or null when left without saving.
///
/// New data is entered one question per screen; existing data is edited with all fields on one screen.
class ModuleScreen extends StatefulWidget {
  const ModuleScreen({super.key, required this.module, required this.record});

  final ModuleDef module;
  final Record record;

  @override
  State<ModuleScreen> createState() => _ModuleScreenState();
}

class _ModuleScreenState extends State<ModuleScreen> {
  late final ModuleDef _m = widget.module;
  late final bool _editAll = widget.record.modules[_m.key] != null;
  late final ModuleData _draft = {
    for (final p in _m.parts) p.key: {...?widget.record.modules[_m.key]?[p.key]},
  };

  int _part = 0;
  int _step = 0;
  final List<int> _stack = [];
  final Set<String> _opened = {};
  bool _showText = false;
  bool _showDetail = false;

  PartDef get _curPart => _m.parts[_part];

  String _get(PartDef p, FieldDef f) => _draft[p.key]?[f.key] ?? '';

  void _set(PartDef p, FieldDef f, String v) => (_draft[p.key] ??= {})[f.key] = v;

  bool _partFilled(PartDef p) => (_draft[p.key] ?? {}).values.any((v) => v.trim().isNotEmpty);

  void _finish() => Navigator.pop(context, cleanModuleData(_m, _draft));

  void _back() {
    if (_editAll) return Navigator.pop(context);
    if (_step > 0) return setState(() => _step--);
    if (_stack.isNotEmpty) {
      return setState(() {
        _part = _stack.removeLast();
        _step = _curPart.fields.length - 1;
      });
    }
    Navigator.pop(context);
  }

  void _next() {
    if (_step < _curPart.fields.length - 1) return setState(() => _step++);
    _finish();
  }

  Future<void> _pickEmotion() async {
    final rec = widget.record;
    final picked = await pickEmotion(context, pickedIds: {for (final x in rec.emotions) x.emotionId});
    if (picked != null) setState(() => rec.emotions.add(EmotionRef.of(picked)));
  }

  @override
  Widget build(BuildContext context) {
    return _editAll ? _buildEditAll() : _buildStep();
  }

  Widget _buildStep() {
    final part = _curPart;
    final f = part.fields[_step];
    final last = _step == part.fields.length - 1;
    final intro = _step == 0 ? (part.help ?? (_part == 0 ? _m.help : null)) : null;
    return ScreenScaffold(
      title: f.question,
      onBack: _back,
      trailing: _dots(part),
      footer: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (last)
            for (var j = 0; j < _m.parts.length; j++)
              if (_m.parts[j].what != null && j != _part)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: SizedBox(
                    width: double.infinity,
                    child: GhostButton(
                      label: '${_partFilled(_m.parts[j]) ? 'Змінити' : '＋ Додати'} ${_m.parts[j].what}',
                      onTap: () => setState(() {
                        _stack.add(_part);
                        _part = j;
                        _step = 0;
                      }),
                    ),
                  ),
                ),
          PrimaryButton(label: last ? 'Зберегти' : 'Далі', onTap: _next),
        ],
      ),
      children: [
        if (_m.showSituation) ..._situation(),
        if (intro != null) HelpText(intro),
        if (f.hint != null) HelpText(f.hint!),
        _field(part, f, wizard: true),
      ],
    );
  }

  Widget? _dots(PartDef part) {
    final t = Tokens.of(context);
    return Row(
      children: [
        for (var i = 0; i < part.fields.length; i++)
          Container(
            width: 8,
            height: 8,
            margin: const EdgeInsets.only(left: 5),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: i <= _step ? t.accent : t.line,
            ),
          ),
      ],
    );
  }

  List<Widget> _situation() {
    final main = _draft['main'] ??= {};
    final open = _showDetail || (main['detail'] ?? '').isNotEmpty;
    return [
      QuoteBox(widget.record.title.isEmpty ? 'Ситуація без опису' : widget.record.title),
      GestureDetector(
        onTap: () => setState(() => _showDetail = !open),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Text(
            open ? 'Сховати' : 'Уточнити ситуацію',
            style: sans(14, w: 600, color: Tokens.of(context).muted).copyWith(
              decoration: TextDecoration.underline,
            ),
          ),
        ),
      ),
      if (open)
        Padding(
          padding: const EdgeInsets.only(top: 8, bottom: 8),
          child: SoftField(
            initial: main['detail'] ?? '',
            hint: 'Доповни опис ситуації',
            onChanged: (v) => main['detail'] = v,
          ),
        ),
      const SizedBox(height: 8),
    ];
  }

  Widget _buildEditAll() {
    final children = <Widget>[
      const HelpText('Усі заповнені поля на одному екрані. Зміни потрібне й збережи.'),
    ];
    if (_m.showSituation) {
      final main = _draft['main'] ??= {};
      children
        ..add(QuoteBox(widget.record.title.isEmpty ? 'Ситуація без опису' : widget.record.title))
        ..add(const SectionLabel('Уточнення ситуації'))
        ..add(SoftField(
          initial: main['detail'] ?? '',
          onChanged: (v) => main['detail'] = v,
        ));
    }
    for (final p in _m.parts) {
      if (p.what != null && !_opened.contains(p.key) && !_partFilled(p)) {
        children.add(Padding(
          padding: const EdgeInsets.only(top: 20),
          child: SizedBox(
            width: double.infinity,
            child: GhostButton(
              label: '＋ Додати ${p.what}',
              onTap: () => setState(() => _opened.add(p.key)),
            ),
          ),
        ));
        continue;
      }
      if (_m.parts.length > 1) {
        children.add(Padding(
          padding: const EdgeInsets.only(top: 24, bottom: 4),
          child: Text(p.label, style: serif(19)),
        ));
      }
      for (final f in p.fields) {
        children
          ..add(SectionLabel(f.question))
          ..add(_field(p, f, wizard: false));
      }
    }
    return ScreenScaffold(
      title: _m.title,
      badge: 'Редагування',
      onBack: _back,
      footer: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          PrimaryButton(label: 'Зберегти зміни', onTap: _finish),
          QuietLink(
            label: 'Прибрати',
            onTap: () => Navigator.pop(context, <String, Map<String, String>>{}),
          ),
        ],
      ),
      children: children,
    );
  }

  Widget _field(PartDef p, FieldDef f, {required bool wizard}) {
    final key = ValueKey('${p.key}.${f.key}');
    switch (f.type) {
      case FieldType.options:
        return _options(p, f, wizard: wizard);
      case FieldType.line:
        return LineField(
          key: key,
          initial: _get(p, f),
          hint: 'Ім’я або роль',
          onChanged: (v) => _set(p, f, v),
        );
      case FieldType.text:
        return SoftField(
          key: key,
          initial: _get(p, f),
          hint: 'Опиши своїми словами',
          onChanged: (v) => _set(p, f, v),
        );
      case FieldType.emotion:
        return _emotion(p, f, key);
    }
  }

  Widget _options(PartDef p, FieldDef f, {required bool wizard}) {
    final current = _get(p, f);
    void toggle(EgoState s) => setState(() => _set(p, f, current == s.name ? '' : s.name));
    if (!wizard) {
      final chosen = egoStateByName(current);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final s in kEgoStates)
                PillChip(label: s.name, hue: s.hue, on: current == s.name, onTap: () => toggle(s)),
            ],
          ),
          if (chosen != null)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text(chosen.description,
                  style: sans(13, color: Tokens.of(context).muted, height: 1.45)),
            ),
        ],
      );
    }
    return Column(
      children: [for (final s in kEgoStates) _optionTile(s, current == s.name, () => toggle(s))],
    );
  }

  Widget _optionTile(EgoState s, bool on, VoidCallback onTap) {
    final t = Tokens.of(context);
    final tint = Tint.of(context, s.hue);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: on ? tint.strong : tint.bg,
        borderRadius: BorderRadius.circular(18),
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
                    padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${on ? '✓ ' : ''}${s.name}',
                            style: sans(16, w: 700, color: tint.fg)),
                        const SizedBox(height: 3),
                        Text(s.description,
                            style: sans(13, color: on ? tint.fg : t.muted, height: 1.4)),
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

  Widget _emotion(PartDef p, FieldDef f, Key key) {
    final rec = widget.record;
    final showText = _showText || _get(p, f).isNotEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (var i = 0; i < rec.emotions.length; i++)
              if (rec.emotions[i].emotion != null)
                EmotionPill(
                  emotion: rec.emotions[i].emotion!,
                  onRemove: () => setState(() => rec.emotions.removeAt(i)),
                ),
            if (rec.emotions.length < kMaxEmotions) AddPill(label: 'Обрати', onTap: _pickEmotion),
            if (!showText) AddPill(label: 'Написати', onTap: () => setState(() => _showText = true)),
          ],
        ),
        if (showText)
          Padding(
            padding: const EdgeInsets.only(top: 14),
            child: SoftField(
              key: key,
              initial: _get(p, f),
              hint: 'Опиши своїми словами',
              onChanged: (v) => _set(p, f, v),
            ),
          ),
      ],
    );
  }
}
