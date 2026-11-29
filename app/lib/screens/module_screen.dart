import 'package:flutter/material.dart';

import '../data/modules.dart';
import '../models/record.dart';
import '../services/diary_store.dart';
import '../services/module_data.dart';
import '../services/record_commit.dart';
import '../services/settings.dart';
import '../services/templates.dart';
import '../widgets/glass.dart';
import '../widgets/record_editors.dart';
import '../widgets/screen_scaffold.dart';
import 'emotion_picker.dart';

/// Full-screen editor of one module of a saved record (work screen), or, with [home], of a note
/// made from a template: the template's questions plus the built-in blocks it asks for.
class ModuleScreen extends StatefulWidget {
  const ModuleScreen({
    super.key,
    required this.store,
    required this.settings,
    required this.record,
    required this.module,
    this.home = false,
  });

  final DiaryStore store;
  final AppSettings settings;

  /// Working copy of the record; it is saved when the screen closes.
  final Record record;
  final ModuleDef module;

  /// True for a note made from a template: every part is edited and a new empty note is dropped.
  final bool home;

  @override
  State<ModuleScreen> createState() => _ModuleScreenState();
}

class _ModuleScreenState extends State<ModuleScreen> {
  final Set<String> _open = {};

  Record get _r => widget.record;

  Future<void> _save() async {
    final navigator = Navigator.of(context);
    if (widget.home) {
      if (_r.id == null && !hasAnyData(widget.module, _r.modules[widget.module.key])) {
        navigator.pop();
        return;
      }
      _r.template ??= widget.module.key;
      if (_r.title.trim().isEmpty) _r.title = widget.module.title;
    }
    await commitRecord(widget.store, _r);
    navigator.pop();
  }

  Future<void> _pick({int? replace}) async {
    final picked = await pickEmotion(
      context,
      pickedIds: {
        for (var i = 0; i < _r.emotions.length; i++)
          if (i != replace) _r.emotions[i].emotionId,
      },
      current: replace == null ? null : _r.emotions[replace].emotion,
    );
    if (picked == null || !mounted) return;
    setState(() {
      if (replace == null) {
        _r.emotions.add(EmotionRef.of(picked));
        _open.add(kBlockEmotions);
      } else {
        _r.emotions[replace] = EmotionRef.of(picked);
      }
    });
  }

  void _toggle(String key) => setState(() => _open.contains(key) ? _open.remove(key) : _open.add(key));

  void _refresh() => setState(() {});

  Widget _block(String key) {
    switch (key) {
      case kBlockEmotions:
        return EmotionsBlock(
          record: _r,
          open: _open.contains(key),
          onToggle: () => _toggle(key),
          onChanged: _refresh,
          onPick: _pick,
          onReplace: (i) => _pick(replace: i),
        );
      case kBlockDetails:
        return DetailsBlock(
          record: _r,
          catalog: widget.settings.catalog,
          open: _open.contains(key),
          onToggle: () => _toggle(key),
          onChanged: _refresh,
        );
      default:
        return ModuleBlock(
          module: moduleByKey(key),
          record: _r,
          all: true,
          open: _open.contains(key),
          onToggle: () => _toggle(key),
          onChanged: _refresh,
          onPickEmotion: _pick,
          onReplaceEmotion: (i) => _pick(replace: i),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final m = widget.module;
    return FlowScaffold(
      onBack: _save,
      lava: [
        for (final x in _r.emotions)
          if (x.emotion != null) x.emotion!.color,
      ],
      actions: [if (m.tip.isNotEmpty) HelpButton(text: m.tip)],
      fab: Fab(done: true, onTap: _save),
      children: [
        ModuleTitle(m, text: m.buttonLabel),
        const SizedBox(height: 16),
        ModuleEditor(
          module: m,
          record: _r,
          showHelp: true,
          showQuote: !widget.home,
          work: !widget.home,
          all: widget.home,
          onChanged: _refresh,
          onPickEmotion: _pick,
          onReplaceEmotion: (i) => _pick(replace: i),
        ),
        if (widget.home) ...[
          const SizedBox(height: 18),
          for (final b in kTemplateBlocks)
            if (m.blocks.contains(b.key)) _block(b.key),
          WorkCheck(value: _r.work, onChanged: (v) => setState(() => _r.work = v)),
        ],
      ],
    );
  }
}
