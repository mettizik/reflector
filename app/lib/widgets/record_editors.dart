import 'package:flutter/material.dart';

import '../data/modules.dart';
import '../models/record.dart';
import '../services/catalog.dart';
import '../services/module_data.dart';
import '../theme.dart';
import '../util.dart';
import 'buttons.dart';
import 'chips.dart';
import 'emotion_shape.dart';
import 'glass.dart';
import 'inputs.dart';
import 'screen_scaffold.dart';

/// Tinted card used as a stage card and as an expandable block.
class TintCard extends StatelessWidget {
  const TintCard({super.key, required this.hue, required this.child, this.onTap});

  final double hue;
  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    final tint = Tint.of(context, hue);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(20, 18, 16, 18),
          decoration: BoxDecoration(
            gradient: tint.card,
            borderRadius: BorderRadius.circular(Dim.rCard),
            border: Border.all(color: t.edge),
          ),
          child: child,
        ),
      ),
    );
  }
}

/// Expandable block: a tap anywhere opens it, a tap on the header closes it.
class ExpandBlock extends StatelessWidget {
  const ExpandBlock({
    super.key,
    required this.title,
    required this.hue,
    required this.open,
    required this.onToggle,
    required this.body,
    this.summary,
    this.onOpenTap,
    this.leading,
  });

  final String title;
  final double hue;
  final bool open;
  final VoidCallback onToggle;

  /// Content of the expanded block.
  final Widget body;

  /// Content of the collapsed block under the title.
  final Widget? summary;

  /// Replaces the default "expand" action of the collapsed block.
  final VoidCallback? onOpenTap;

  /// Mark shown before the title.
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    final tint = Tint.of(context, hue);
    final header = GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: open ? onToggle : (onOpenTap ?? onToggle),
      child: Row(
        children: [
          if (leading != null) ...[leading!, const SizedBox(width: 10)],
          Expanded(child: Text(title, style: sans(16, w: 700, color: tint.fg))),
          AnimatedRotation(
            turns: open ? 0.5 : 0,
            duration: const Duration(milliseconds: 200),
            child: Icon(Icons.keyboard_arrow_down_rounded, color: tint.fg),
          ),
        ],
      ),
    );
    return TintCard(
      hue: hue,
      onTap: open ? null : (onOpenTap ?? onToggle),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          header,
          if (open) ...[const SizedBox(height: 14), body] else if (summary != null) ...[
            const SizedBox(height: 8),
            DefaultTextStyle(style: sans(14, w: 600, color: t.ink, height: 1.4), child: summary!),
          ],
        ],
      ),
    );
  }
}

/// Card of the "what to record" stage: title, help button and a summary.
class HubCard extends StatelessWidget {
  const HubCard({
    super.key,
    required this.title,
    required this.hue,
    required this.tip,
    required this.onTap,
    this.summary = '',
    this.filled = false,
    this.leading,
  });

  final String title;
  final double hue;
  final String tip;
  final String summary;
  final bool filled;
  final VoidCallback onTap;

  /// Mark shown before the title.
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    final tint = Tint.of(context, hue);
    return TintCard(
      hue: hue,
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (leading != null) ...[leading!, const SizedBox(width: 10)],
              Expanded(child: Text(title, style: sans(16, w: 700, color: tint.fg))),
              if (filled) Text('Змінити', style: sans(13, w: 700, color: tint.fg)),
              const SizedBox(width: 10),
              HelpButton(text: tip, size: Dim.iconButtonSmall),
            ],
          ),
          if (summary.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(summary, style: sans(14, w: 600, height: 1.4)),
          ],
        ],
      ),
    );
  }
}

/// Expandable block with the chosen emotions.
class EmotionsBlock extends StatelessWidget {
  const EmotionsBlock({
    super.key,
    required this.record,
    required this.open,
    required this.onToggle,
    required this.onChanged,
    required this.onPick,
    required this.onReplace,
  });

  final Record record;
  final bool open;
  final VoidCallback onToggle;
  final VoidCallback onChanged;

  /// Opens the emotion picker to add an emotion.
  final VoidCallback onPick;
  final void Function(int index) onReplace;

  @override
  Widget build(BuildContext context) {
    return ExpandBlock(
      title: 'Емоції',
      hue: kEmotionHue,
      open: open,
      onToggle: onToggle,
      onOpenTap: record.emotions.isEmpty ? onPick : null,
      summary: record.emotions.isEmpty
          ? null
          : Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final x in record.emotions)
                  if (x.emotion != null) EmotionPill(emotion: x.emotion!),
              ],
            ),
      body: EmotionsEditor(record: record, onChanged: onChanged, onAdd: onPick, onReplace: onReplace),
    );
  }
}

/// One-line summary of the date, time and chosen attributes of [r].
String attrSummary(Record r) => [
      '${formatDay(r.ts)}, ${hm(r.ts.hour, r.ts.minute)}',
      for (final k in Record.kAttrKeys) ...?r.attrs[k],
    ].join(' · ');

/// Expandable block with the date, time and attribute groups.
class DetailsBlock extends StatelessWidget {
  const DetailsBlock({
    super.key,
    required this.record,
    required this.catalog,
    required this.open,
    required this.onToggle,
    required this.onChanged,
  });

  final Record record;
  final Catalog catalog;
  final bool open;
  final VoidCallback onToggle;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    return ExpandBlock(
      title: 'Деталі',
      hue: kDetailsHue,
      open: open,
      onToggle: onToggle,
      summary: Text(attrSummary(record)),
      body: AttrsEditor(record: record, catalog: catalog, onChanged: onChanged),
    );
  }
}

/// Expandable block with the fields of one module; with [all] every part is shown.
class ModuleBlock extends StatelessWidget {
  const ModuleBlock({
    super.key,
    required this.module,
    required this.record,
    required this.open,
    required this.onToggle,
    required this.onChanged,
    required this.onPickEmotion,
    required this.onReplaceEmotion,
    this.all = false,
  });

  final ModuleDef module;
  final Record record;
  final bool open;
  final VoidCallback onToggle;
  final VoidCallback onChanged;
  final VoidCallback onPickEmotion;
  final void Function(int index) onReplaceEmotion;
  final bool all;

  @override
  Widget build(BuildContext context) {
    final data = record.modules[module.key];
    final filled = all ? hasAnyData(module, data) : hasData(module, data, work: false);
    return ExpandBlock(
      title: module.title,
      hue: module.hue,
      leading: moduleMark(module, 22),
      open: open,
      onToggle: onToggle,
      summary: filled ? Text(moduleSummary(module, data!, all: all)) : null,
      body: ModuleEditor(
        module: module,
        record: record,
        showHelp: true,
        all: all,
        onChanged: onChanged,
        onPickEmotion: onPickEmotion,
        onReplaceEmotion: onReplaceEmotion,
      ),
    );
  }
}

/// Heading of a module screen: its mark and name.
class ModuleTitle extends StatelessWidget {
  const ModuleTitle(this.module, {super.key, this.text});

  final ModuleDef module;

  /// Replaces the module title.
  final String? text;

  @override
  Widget build(BuildContext context) {
    final mark = moduleMark(module, 34);
    return Row(
      children: [
        if (mark != null) ...[mark, const SizedBox(width: 12)],
        Expanded(child: Text(text ?? module.title, style: serif(26, height: 1.2))),
      ],
    );
  }
}

/// Checkbox row that marks a record for working through later.
class WorkCheck extends StatelessWidget {
  const WorkCheck({super.key, required this.value, required this.onChanged});

  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Glass(
      radius: Dim.rInner,
      onTap: () => onChanged(!value),
      padding: const EdgeInsets.fromLTRB(8, 8, 16, 8),
      child: Row(
        children: [
          Checkbox(value: value, onChanged: (v) => onChanged(v ?? false)),
          const SizedBox(width: 4),
          Expanded(
            child: Text(
              'Хочу повернутися до цієї ситуації пізніше й розібрати її докладніше.',
              style: sans(15, height: 1.45),
            ),
          ),
        ],
      ),
    );
  }
}

/// Chosen emotions: a tap on a chip replaces the emotion, the cross removes it, the button adds one.
class EmotionsEditor extends StatelessWidget {
  const EmotionsEditor({
    super.key,
    required this.record,
    required this.onChanged,
    required this.onAdd,
    required this.onReplace,
  });

  final Record record;
  final VoidCallback onChanged;
  final VoidCallback onAdd;
  final void Function(int index) onReplace;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (var i = 0; i < record.emotions.length; i++)
          if (record.emotions[i].emotion != null)
            EmotionPill(
              size: ChipSize.large,
              emotion: record.emotions[i].emotion!,
              onTap: () => onReplace(i),
              onRemove: () {
                record.emotions.removeAt(i);
                onChanged();
              },
            ),
        if (record.emotions.length < kMaxEmotions)
          AddPill(size: ChipSize.large, label: '＋ Додати емоцію', onTap: onAdd),
      ],
    );
  }
}

/// Fields of one module (ego state or CBT chain) written straight into the record.
class ModuleEditor extends StatefulWidget {
  const ModuleEditor({
    super.key,
    required this.module,
    required this.record,
    required this.onChanged,
    required this.onPickEmotion,
    required this.onReplaceEmotion,
    this.showHelp = false,
    this.showQuote = false,
    this.work = false,
    this.all = false,
  });

  final ModuleDef module;
  final Record record;
  final VoidCallback onChanged;
  final VoidCallback onPickEmotion;
  final void Function(int index) onReplaceEmotion;

  /// Whether the long module explanation is shown above the fields.
  final bool showHelp;

  /// Whether the situation text is quoted above the fields (for modules that do not quote it).
  final bool showQuote;

  /// Edits the work parts of the module instead of the situation parts.
  final bool work;

  /// Edits every part of the module, whichever screen it belongs to.
  final bool all;

  @override
  State<ModuleEditor> createState() => _ModuleEditorState();
}

class _ModuleEditorState extends State<ModuleEditor> {
  final Set<String> _opened = {};

  ModuleDef get _m => widget.module;
  Record get _r => widget.record;

  String _get(PartDef p, FieldDef f) => _r.modules[_m.key]?[p.key]?[f.key] ?? '';

  void _set(PartDef p, FieldDef f, String v) {
    _r.modules.putIfAbsent(_m.key, () => {}).putIfAbsent(p.key, () => {})[f.key] = v;
  }

  bool _has(PartDef p) => (_r.modules[_m.key]?[p.key] ?? const <String, String>{})
      .values
      .any((v) => v.trim().isNotEmpty);

  List<PartDef> get _parts => widget.all ? _m.parts : (widget.work ? _m.workParts : _m.situationParts);

  bool get _filled => widget.all
      ? hasAnyData(_m, _r.modules[_m.key])
      : hasData(_m, _r.modules[_m.key], work: widget.work);

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.showHelp && _m.help != null && !widget.work)
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Text(_m.help!, style: sans(14, color: t.muted, height: 1.5)),
          ),
        if (widget.showQuote && !_m.showSituation)
          QuoteBox(_r.title.isEmpty ? 'Запис без опису' : _r.title),
        if (_m.showSituation) ...[
          QuoteBox(_r.title.isEmpty ? 'Запис без опису' : _r.title),
          Padding(
            padding: const EdgeInsets.only(bottom: 18),
            child: SoftField(
              key: ValueKey('${_m.key}-detail'),
              initial: _r.modules[_m.key]?['main']?['detail'] ?? '',
              hint: 'Уточни ситуацію, якщо хочеться',
              minLines: 2,
              onChanged: (v) =>
                  _r.modules.putIfAbsent(_m.key, () => {}).putIfAbsent('main', () => {})['detail'] = v,
            ),
          ),
        ],
        for (final p in _parts) _part(p),
        if (_filled)
          Center(
            child: QuietLink(
              label: 'Прибрати цей блок',
              onTap: () {
                final data = _r.modules[_m.key];
                for (final p in _parts) {
                  data?.remove(p.key);
                }
                if (data != null && data.isEmpty) _r.modules.remove(_m.key);
                widget.onChanged();
              },
            ),
          ),
      ],
    );
  }

  Widget _part(PartDef p) {
    final t = Tokens.of(context);
    if (p.what != null && !widget.work && !_opened.contains(p.key) && !_has(p)) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: SizedBox(
          width: double.infinity,
          child: SecondaryButton(
            expand: true,
            label: '＋ Додати ${p.what}',
            onTap: () => setState(() => _opened.add(p.key)),
          ),
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_parts.length > 1) Text(p.label, style: serif(19)),
          if (p.help != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(p.help!, style: sans(14, color: t.muted, height: 1.5)),
            ),
          for (final f in p.fields) _field(p, f),
        ],
      ),
    );
  }

  Widget _field(PartDef p, FieldDef f) {
    final t = Tokens.of(context);
    final key = ValueKey('${_m.key}-${p.key}-${f.key}');
    final Widget input;
    switch (f.type) {
      case FieldType.options:
        final selected = egoStateByName(_get(p, f));
        input = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final s in kEgoStates)
                  PillChip(
                    label: s.name,
                    hue: s.hue,
                    on: _get(p, f) == s.name,
                    onTap: () => setState(() => _set(p, f, _get(p, f) == s.name ? '' : s.name)),
                  ),
              ],
            ),
            if (selected != null)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text(selected.description, style: sans(13, color: t.muted, height: 1.4)),
              ),
          ],
        );
      case FieldType.line:
        input = LineField(
          key: key,
          initial: _get(p, f),
          hint: f.hint,
          onChanged: (v) => _set(p, f, v),
        );
      case FieldType.emotion:
        input = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (var i = 0; i < _r.emotions.length; i++)
                    if (_r.emotions[i].emotion != null)
                      EmotionPill(
                        emotion: _r.emotions[i].emotion!,
                        onTap: () => widget.onReplaceEmotion(i),
                        onRemove: () {
                          _r.emotions.removeAt(i);
                          widget.onChanged();
                        },
                      ),
                  if (_r.emotions.length < kMaxEmotions)
                    AddPill(label: '＋ Обрати', onTap: widget.onPickEmotion),
                ],
              ),
            ),
            SoftField(key: key, initial: _get(p, f), hint: f.hint, onChanged: (v) => _set(p, f, v)),
          ],
        );
      case FieldType.text:
        input = SoftField(key: key, initial: _get(p, f), hint: f.hint, onChanged: (v) => _set(p, f, v));
    }
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(f.question, style: sans(14, w: 700)),
          ),
          input,
        ],
      ),
    );
  }
}

/// Date, time and the three expandable attribute groups.
class AttrsEditor extends StatefulWidget {
  const AttrsEditor({super.key, required this.record, required this.catalog, required this.onChanged});

  final Record record;
  final Catalog catalog;
  final VoidCallback onChanged;

  @override
  State<AttrsEditor> createState() => _AttrsEditorState();
}

class _AttrsEditorState extends State<AttrsEditor> {
  final Set<String> _open = {};
  String? _adding;
  String _word = '';
  int _gen = 0;

  Record get _r => widget.record;

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final d = await showDatePicker(
      context: context,
      initialDate: _r.ts.isAfter(now) ? now : _r.ts,
      firstDate: DateTime(2020),
      lastDate: now,
    );
    if (d == null) return;
    setState(() => _r.ts = DateTime(d.year, d.month, d.day, _r.ts.hour, _r.ts.minute));
    widget.onChanged();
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
    widget.onChanged();
  }

  Widget _stamp(IconData icon, String text, VoidCallback onTap) {
    final t = Tokens.of(context);
    return SizedBox(
      height: Dim.fieldH,
      child: Glass(
        radius: Dim.rInner,
        onTap: onTap,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          children: [
            Icon(icon, size: 19, color: t.muted),
            const SizedBox(width: 10),
            Text(text, style: sans(16, w: 700)),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: Row(
            children: [
              Expanded(child: _stamp(Icons.calendar_today_outlined, formatDay(_r.ts), _pickDate)),
              const SizedBox(width: 10),
              _stamp(Icons.schedule_rounded, hm(_r.ts.hour, _r.ts.minute), _pickTime),
            ],
          ),
        ),
        for (final g in kAttrGroups) _group(g),
      ],
    );
  }

  Widget _group(AttrGroup g) {
    final sel = _r.attrs.putIfAbsent(g.key, () => <String>[]);
    final open = _open.contains(g.key);
    final options = widget.catalog.items(g.key);
    return ExpandBlock(
      title: g.title,
      hue: g.hue,
      open: open,
      onToggle: () => setState(() => open ? _open.remove(g.key) : _open.add(g.key)),
      summary: sel.isEmpty ? null : Text(sel.join(' · ')),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final o in [...options, ...sel.where((x) => !options.contains(x))])
                PillChip(
                  label: o,
                  hue: g.hue,
                  on: sel.contains(o),
                  onTap: () {
                    setState(() => sel.contains(o) ? sel.remove(o) : sel.add(o));
                    widget.onChanged();
                  },
                ),
              if (_adding != g.key) AddPill(label: '＋ Своє', onTap: () => setState(() => _adding = g.key)),
            ],
          ),
          if (_adding == g.key)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Row(
                children: [
                  Expanded(
                    child: LineField(
                      key: ValueKey('own-${g.key}-$_gen'),
                      initial: '',
                      hint: 'Своє слово',
                      maxLength: 30,
                      autofocus: true,
                      onChanged: (v) => _word = v,
                    ),
                  ),
                  const SizedBox(width: 8),
                  SecondaryButton(
                    label: 'Додати',
                    onTap: () {
                      final v = _word.trim();
                      setState(() {
                        if (v.isNotEmpty && !sel.contains(v)) sel.add(v);
                        _adding = null;
                        _word = '';
                        _gen++;
                      });
                      widget.onChanged();
                    },
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
