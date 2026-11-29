import 'package:flutter/material.dart';

import '../data/modules.dart';
import '../models/record.dart';
import '../services/diary_store.dart';
import '../services/module_data.dart';
import '../services/record_commit.dart';
import '../theme.dart';
import '../util.dart';
import '../widgets/chips.dart';
import '../widgets/glass.dart';
import '../widgets/inputs.dart';
import '../widgets/record_editors.dart';
import '../widgets/screen_scaffold.dart';
import 'emotion_picker.dart';

/// Stages of the creation flow; editing uses a single screen with expandable blocks.
enum _Stage { sit, hub, emo, ego, cbt, attrs, edit }

/// Records a situation (or a standalone emotion) stage by stage, or edits an existing record.
class RecordFlow extends StatefulWidget {
  const RecordFlow({super.key, required this.store, required this.record, required this.create});

  final DiaryStore store;
  final Record record;

  /// True for a new record (stage by stage), false when editing a saved one.
  final bool create;

  @override
  State<RecordFlow> createState() => _RecordFlowState();
}

class _RecordFlowState extends State<RecordFlow> {
  Record get _r => widget.record;
  bool get _editing => !widget.create;

  late _Stage _stage = !widget.create
      ? _Stage.edit
      : (widget.record.isEmotionOnly ? _Stage.attrs : _Stage.sit);

  final Set<String> _open = {};
  bool _tagOpen = false;
  String _tagInput = '';
  int _tagGen = 0;

  List<Color> get _lava => [
        for (final x in _r.emotions)
          if (x.emotion != null) x.emotion!.color,
      ];

  void _refresh() => setState(() {});

  Future<void> _save() async {
    final navigator = Navigator.of(context);
    await commitRecord(widget.store, _r);
    navigator.pop();
  }

  Future<void> _delete() async {
    final navigator = Navigator.of(context);
    if (!await confirm(context, 'Видалити запис?')) return;
    await widget.store.delete(_r);
    navigator.pop();
  }

  void _go(_Stage s) => setState(() => _stage = s);

  void _back() {
    switch (_stage) {
      case _Stage.sit:
      case _Stage.edit:
        _save();
      case _Stage.hub:
        _go(_Stage.sit);
      case _Stage.attrs:
        if (_r.isEmotionOnly) {
          _save();
        } else {
          _go(_Stage.hub);
        }
      case _Stage.emo:
      case _Stage.ego:
      case _Stage.cbt:
        _go(_Stage.hub);
    }
  }

  void _next() {
    switch (_stage) {
      case _Stage.sit:
        _go(_Stage.hub);
      case _Stage.hub:
        _go(_Stage.attrs);
      case _Stage.emo:
      case _Stage.ego:
      case _Stage.cbt:
        _go(_Stage.hub);
      case _Stage.attrs:
      case _Stage.edit:
        _save();
    }
  }

  /// Opens the emotion picker. The first emotion leads to its own stage (or opens its block).
  Future<void> _pick({bool first = false}) async {
    final picked = await pickEmotion(context, pickedIds: {for (final x in _r.emotions) x.emotionId});
    if (picked == null || !mounted) return;
    setState(() {
      _r.emotions.add(EmotionRef.of(picked));
      if (first) {
        if (_editing) {
          _open.add('emo');
        } else {
          _stage = _Stage.emo;
        }
      }
    });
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
      _tagGen++;
    });
  }

  @override
  Widget build(BuildContext context) {
    return FlowScaffold(
      onBack: _back,
      lava: _lava,
      center: _dots(),
      actions: _actions(),
      fab: Fab(done: _isDone, onTap: _next),
      onSwipe: _editing ? null : _swipe,
      children: _body(),
    );
  }

  /// Swipe left goes forward (never saves), swipe right goes back.
  void _swipe(int direction) {
    if (direction > 0) {
      if (_stage != _Stage.attrs) _next();
    } else {
      _back();
    }
  }

  bool get _isDone => _stage != _Stage.sit && _stage != _Stage.hub;

  Widget? _dots() {
    if (_r.isEmotionOnly || _editing) return null;
    final active = switch (_stage) {
      _Stage.sit => 0,
      _Stage.attrs => 2,
      _ => 1,
    };
    return StageDots(active: active);
  }

  List<Widget> _actions() {
    switch (_stage) {
      case _Stage.sit:
        return const [HelpButton(text: kSituationTip)];
      case _Stage.attrs:
        return const [HelpButton(text: kAttrsTip)];
      case _Stage.emo:
        return const [HelpButton(text: kEmotionTip)];
      case _Stage.ego:
      case _Stage.cbt:
        return [HelpButton(text: moduleByKey(_stage.name).tip)];
      case _Stage.edit:
        if (_r.id == null) return const [];
        return [
          const _EditBadge(),
          GlassCircle(icon: Icons.delete_outline_rounded, onTap: _delete, semanticLabel: 'Видалити'),
        ];
      case _Stage.hub:
        return const [];
    }
  }

  List<Widget> _body() {
    switch (_stage) {
      case _Stage.sit:
        return _situationFields();
      case _Stage.hub:
        return _hub();
      case _Stage.emo:
        return [EmotionsEditor(record: _r, onChanged: _refresh, onAdd: _pick)];
      case _Stage.ego:
      case _Stage.cbt:
        return [
          ModuleEditor(
            module: moduleByKey(_stage.name),
            record: _r,
            onChanged: _refresh,
            onPickEmotion: _pick,
          ),
        ];
      case _Stage.attrs:
        return [
          if (_r.isEmotionOnly) ...[
            EmotionsEditor(record: _r, onChanged: _refresh, onAdd: _pick),
            const SizedBox(height: 18),
          ],
          AttrsEditor(record: _r, onChanged: _refresh),
        ];
      case _Stage.edit:
        return _editBlocks();
    }
  }

  // ---------- situation fields ----------

  List<Widget> _situationFields() => [
        SoftField(
          initial: _r.title,
          hint: kSituationHint,
          minLines: 7,
          maxLines: 14,
          onChanged: (v) => _r.title = v,
        ),
        const SizedBox(height: 14),
        _tags(),
        const SizedBox(height: 14),
        _workCheck(),
      ];

  Widget _tags() {
    final pool = <String>[...kDefaultCategories];
    for (final c in widget.store.categories) {
      if (!pool.any((p) => p.toLowerCase() == c.toLowerCase())) pool.add(c);
    }
    final free = [for (final c in pool) if (!_r.tags.contains(c)) c];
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
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Glass(
              radius: 22,
              padding: const EdgeInsets.all(14),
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
                          key: ValueKey('tag$_tagGen'),
                          initial: '',
                          hint: 'Нова категорія',
                          maxLength: 30,
                          onChanged: (v) => _tagInput = v,
                        ),
                      ),
                      TextButton(onPressed: () => _addTag(_tagInput), child: const Text('Додати')),
                    ],
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _workCheck() {
    final t = Tokens.of(context);
    return Glass(
      radius: 20,
      onTap: () => setState(() => _r.work = !_r.work),
      padding: const EdgeInsets.fromLTRB(8, 8, 16, 8),
      child: Row(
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
    );
  }

  // ---------- hub ----------

  List<Widget> _hub() => [
        HubCard(
          title: 'Емоції',
          hue: kEmotionHue,
          tip: kEmotionTip,
          filled: _r.emotions.isNotEmpty,
          summary: _r.emotions.map((x) => x.emotion?.name ?? '').where((n) => n.isNotEmpty).join(', '),
          onTap: () => _r.emotions.isEmpty ? _pick(first: true) : _go(_Stage.emo),
        ),
        for (final m in kModules)
          HubCard(
            title: m.title,
            hue: m.hue,
            tip: m.tip,
            filled: _moduleFilled(m),
            summary: _moduleFilled(m) ? moduleSummary(m, _r.modules[m.key]!) : '',
            onTap: () => _go(m.key == 'ego' ? _Stage.ego : _Stage.cbt),
          ),
      ];

  bool _moduleFilled(ModuleDef m) {
    final d = _r.modules[m.key];
    return d != null && cleanModuleData(m, d).isNotEmpty;
  }

  // ---------- edit mode ----------

  List<Widget> _editBlocks() {
    final emoOnly = _r.isEmotionOnly;
    return [
      if (!emoOnly) ...[
        ..._situationFields(),
        const SectionLabel('Що зафіксувати? Усе необов’язково.'),
      ],
      ExpandBlock(
        title: 'Емоції',
        hue: kEmotionHue,
        open: _open.contains('emo'),
        onToggle: () => _toggle('emo'),
        onOpenTap: _r.emotions.isEmpty ? () => _pick(first: true) : null,
        summary: _r.emotions.isEmpty
            ? null
            : Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final x in _r.emotions)
                    if (x.emotion != null) EmotionPill(emotion: x.emotion!),
                ],
              ),
        body: EmotionsEditor(record: _r, onChanged: _refresh, onAdd: _pick),
      ),
      if (!emoOnly)
        for (final m in kModules)
          ExpandBlock(
            title: m.title,
            hue: m.hue,
            open: _open.contains(m.key),
            onToggle: () => _toggle(m.key),
            summary: _moduleFilled(m) ? Text(moduleSummary(m, _r.modules[m.key]!)) : null,
            body: ModuleEditor(
              module: m,
              record: _r,
              showHelp: true,
              onChanged: _refresh,
              onPickEmotion: _pick,
            ),
          ),
      ExpandBlock(
        title: 'Деталі',
        hue: 200,
        open: _open.contains('attrs'),
        onToggle: () => _toggle('attrs'),
        summary: Text(_attrSummary()),
        body: AttrsEditor(record: _r, onChanged: _refresh),
      ),
    ];
  }

  void _toggle(String key) => setState(() => _open.contains(key) ? _open.remove(key) : _open.add(key));

  String _attrSummary() => [
        '${formatDay(_r.ts)}, ${hm(_r.ts.hour, _r.ts.minute)}',
        for (final k in Record.kAttrKeys) ...?_r.attrs[k],
      ].join(' · ');
}

class _EditBadge extends StatelessWidget {
  const _EditBadge();

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    return Glass(
      radius: 20,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      child: Text('Редагування', style: sans(12, w: 700, color: t.accent)),
    );
  }
}
