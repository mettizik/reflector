import 'package:flutter/material.dart';

import '../data/modules.dart';
import '../models/record.dart';
import '../services/catalog.dart';
import '../services/diary_store.dart';
import '../services/features.dart';
import '../services/module_data.dart';
import '../services/record_commit.dart';
import '../services/settings.dart';
import '../theme.dart';
import '../util.dart';
import '../widgets/buttons.dart';
import '../widgets/chips.dart';
import '../widgets/emotion_shape.dart';
import '../widgets/glass.dart';
import '../widgets/inputs.dart';
import '../widgets/record_editors.dart';
import '../widgets/record_view.dart';
import '../widgets/screen_scaffold.dart';
import 'emotion_picker.dart';

/// Stages of the creation flow; editing uses a single screen with expandable blocks.
enum _Stage { sit, hub, emo, module, attrs, view, edit }

/// Records a situation (or a standalone emotion) stage by stage, or shows a saved record
/// read-only with a separate switch to editing.
class RecordFlow extends StatefulWidget {
  const RecordFlow({
    super.key,
    required this.store,
    required this.settings,
    required this.record,
    required this.create,
  });

  final DiaryStore store;
  final AppSettings settings;
  final Record record;

  /// True for a new record (stage by stage), false for a saved one (view first, then edit).
  final bool create;

  @override
  State<RecordFlow> createState() => _RecordFlowState();
}

class _RecordFlowState extends State<RecordFlow> {
  Record get _r => widget.record;
  bool get _editing => !widget.create;
  Features get _features => widget.settings.features;

  List<_Stage> get _steps => [
        for (final s in _features.steps)
          switch (s) {
            FlowStep.situation => _Stage.sit,
            FlowStep.hub => _Stage.hub,
            FlowStep.details => _Stage.attrs,
          },
      ];

  bool get _workAvailable => _features.workModules.isNotEmpty || _r.work;

  /// Key of the module opened on the module stage.
  String _module = '';

  late _Stage _stage = !widget.create
      ? _Stage.view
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
      case _Stage.view:
        Navigator.of(context).pop();
      case _Stage.sit:
      case _Stage.edit:
        _save();
      case _Stage.emo:
      case _Stage.module:
        _go(_Stage.hub);
      case _Stage.hub:
      case _Stage.attrs:
        final index = _steps.indexOf(_stage);
        if (_r.isEmotionOnly || index <= 0) {
          _save();
        } else {
          _go(_steps[index - 1]);
        }
    }
  }

  void _next() {
    switch (_stage) {
      case _Stage.sit:
      case _Stage.hub:
      case _Stage.attrs:
        final index = _steps.indexOf(_stage);
        if (index + 1 < _steps.length) {
          _go(_steps[index + 1]);
        } else {
          _save();
        }
      case _Stage.emo:
      case _Stage.module:
        _go(_Stage.hub);
      case _Stage.view:
        _go(_Stage.edit);
      case _Stage.edit:
        _save();
    }
  }

  /// Opens the emotion picker. The first emotion leads to its own stage (or opens its block).
  /// With [replace] the emotion at that index is changed: the map opens with it selected.
  Future<void> _pick({bool first = false, int? replace}) async {
    final current = replace == null ? null : _r.emotions[replace].emotion;
    final picked = await pickEmotion(
      context,
      pickedIds: {
        for (var i = 0; i < _r.emotions.length; i++)
          if (i != replace) _r.emotions[i].emotionId,
      },
      current: current,
    );
    if (picked == null || !mounted) return;
    setState(() {
      if (replace != null) {
        _r.emotions[replace] = EmotionRef.of(picked);
        return;
      }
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

  void _replace(int index) => _pick(replace: index);

  Future<void> _addTag(String raw) async {
    final value = raw.trim();
    if (value.isEmpty) return;
    final catalog = widget.settings.catalog;
    final known = indexOfLabel(catalog.items(kCategoriesKey), value);
    final stored =
        known >= 0 ? catalog.items(kCategoriesKey)[known] : catalog.add(kCategoriesKey, value);
    if (stored == null) return;
    await widget.settings.persist();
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
      fab: _stage == _Stage.view
          ? Fab(icon: Icons.edit_outlined, tinted: false, semanticLabel: 'Редагувати', onTap: _next)
          : Fab(done: _isDone, onTap: _next),
      onSwipe: _editing ? null : _swipe,
      children: _body(),
    );
  }

  /// Swipe left goes forward (never saves), swipe right goes back.
  void _swipe(int direction) {
    if (direction > 0) {
      if (_stage != _steps.last) _next();
    } else {
      _back();
    }
  }

  bool get _isDone => _subStage || _stage == _steps.last;

  bool get _subStage => _stage == _Stage.emo || _stage == _Stage.module;

  void _openModule(String key) {
    _module = key;
    _go(_Stage.module);
  }

  Widget? _dots() {
    if (_r.isEmotionOnly || _editing || _steps.length < 2) return null;
    final shown = _subStage ? _Stage.hub : _stage;
    return StageDots(active: _steps.indexOf(shown), count: _steps.length);
  }

  List<Widget> _actions() {
    switch (_stage) {
      case _Stage.sit:
        return const [HelpButton(text: kSituationTip)];
      case _Stage.attrs:
        return const [HelpButton(text: kAttrsTip)];
      case _Stage.emo:
        return const [HelpButton(text: kEmotionTip)];
      case _Stage.module:
        final tip = moduleByKey(_module).tip;
        return [if (tip.isNotEmpty) HelpButton(text: tip)];
      case _Stage.view:
        return _r.id == null ? const [] : [_deleteButton()];
      case _Stage.edit:
        return [
          const _EditBadge(),
          if (_r.id != null) _deleteButton(),
        ];
      case _Stage.hub:
        return const [];
    }
  }

  Widget _deleteButton() =>
      GlassCircle(icon: Icons.delete_outline_rounded, onTap: _delete, semanticLabel: 'Видалити');

  List<Widget> _body() {
    switch (_stage) {
      case _Stage.sit:
        return _situationFields();
      case _Stage.hub:
        return _hub();
      case _Stage.emo:
        return [EmotionsEditor(record: _r, onChanged: _refresh, onAdd: _pick, onReplace: _replace)];
      case _Stage.module:
        final module = moduleByKey(_module);
        return [
          Padding(padding: const EdgeInsets.only(bottom: 14), child: ModuleTitle(module)),
          ModuleEditor(
            module: module,
            record: _r,
            onChanged: _refresh,
            onPickEmotion: _pick,
            onReplaceEmotion: _replace,
          ),
        ];
      case _Stage.attrs:
        return [
          if (_r.isEmotionOnly) ...[
            EmotionsEditor(record: _r, onChanged: _refresh, onAdd: _pick, onReplace: _replace),
            const SizedBox(height: 18),
          ],
          AttrsEditor(record: _r, catalog: widget.settings.catalog, onChanged: _refresh),
        ];
      case _Stage.view:
        return [RecordView(record: _r)];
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
        if (_workAvailable) ...[
          const SizedBox(height: 14),
          _workCheck(),
        ],
      ];

  Widget _tags() {
    final pool = widget.settings.catalog.items(kCategoriesKey);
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
              radius: Dim.rInner,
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
                      const SizedBox(width: 8),
                      SecondaryButton(label: 'Додати', onTap: () => _addTag(_tagInput)),
                    ],
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _workCheck() =>
      WorkCheck(value: _r.work, onChanged: (v) => setState(() => _r.work = v));

  // ---------- hub ----------

  /// Modules with situation parts that are switched on or already hold an answer.
  List<ModuleDef> get _situationModules => [
        for (final m in allModules)
          if (m.situationParts.isNotEmpty &&
              (_features.moduleOn(m.key, FeatureScreen.situation) || hasData(m, _r.modules[m.key], work: false)))
            m,
      ];

  bool _filled(ModuleDef m) => hasData(m, _r.modules[m.key], work: false);

  List<Widget> _hub() => [
        if (_features.has(Feature.emotions))
          HubCard(
            title: 'Емоції',
            hue: kEmotionHue,
            tip: kEmotionTip,
            filled: _r.emotions.isNotEmpty,
            summary: _r.emotions.map((x) => x.emotion?.name ?? '').where((n) => n.isNotEmpty).join(', '),
            onTap: () => _r.emotions.isEmpty ? _pick(first: true) : _go(_Stage.emo),
          ),
        for (final m in _features.situationModules)
          HubCard(
            title: m.title,
            hue: m.hue,
            tip: m.tip,
            filled: _filled(m),
            leading: moduleMark(m, 22),
            summary: _filled(m) ? moduleSummary(m, _r.modules[m.key]!) : '',
            onTap: () => _openModule(m.key),
          ),
      ];

  // ---------- edit mode ----------

  List<Widget> _editBlocks() {
    final emoOnly = _r.isEmotionOnly;
    final showEmotions = _features.has(Feature.emotions) || _r.emotions.isNotEmpty;
    final showDetails = _features.has(Feature.details) ||
        Record.kAttrKeys.any((k) => (_r.attrs[k] ?? const <String>[]).isNotEmpty);
    final modules = emoOnly ? const <ModuleDef>[] : _situationModules;
    return [
      if (!emoOnly) ...[
        ..._situationFields(),
        if (showEmotions || showDetails || modules.isNotEmpty)
          const SectionLabel('Що зафіксувати? Усе необов’язково.'),
      ],
      if (showEmotions)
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
          body: EmotionsEditor(record: _r, onChanged: _refresh, onAdd: _pick, onReplace: _replace),
        ),
      for (final m in modules) _moduleBlock(m),
      if (!emoOnly)
        for (final m in _extraModules) _moduleBlock(m, all: true),
      if (showDetails)
        ExpandBlock(
          title: 'Деталі',
          hue: 200,
          open: _open.contains('attrs'),
          onToggle: () => _toggle('attrs'),
          summary: Text(_attrSummary()),
          body: AttrsEditor(record: _r, catalog: widget.settings.catalog, onChanged: _refresh),
        ),
    ];
  }

  /// Modules that hold answers but are not shown in the situation (a note from the main screen,
  /// or a module switched off later).
  List<ModuleDef> get _extraModules => [
        for (final m in allModules)
          if (!_situationModules.contains(m) && hasAnyData(m, _r.modules[m.key])) m,
      ];

  Widget _moduleBlock(ModuleDef m, {bool all = false}) {
    final filled = all ? hasAnyData(m, _r.modules[m.key]) : _filled(m);
    return ExpandBlock(
      title: m.title,
      hue: m.hue,
      leading: moduleMark(m, 22),
      open: _open.contains(m.key),
      onToggle: () => _toggle(m.key),
      summary: filled ? Text(moduleSummary(m, _r.modules[m.key]!, all: all)) : null,
      body: ModuleEditor(
        module: m,
        record: _r,
        showHelp: true,
        all: all,
        onChanged: _refresh,
        onPickEmotion: _pick,
        onReplaceEmotion: _replace,
      ),
    );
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
      radius: Dim.rInner,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      child: Text('Редагування', style: sans(12, w: 700, color: t.accent)),
    );
  }
}
