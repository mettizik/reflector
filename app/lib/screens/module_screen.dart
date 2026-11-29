import 'package:flutter/material.dart';

import '../data/modules.dart';
import '../models/record.dart';
import '../services/diary_store.dart';
import '../services/module_data.dart';
import '../services/record_commit.dart';
import '../widgets/glass.dart';
import '../widgets/record_editors.dart';
import '../widgets/screen_scaffold.dart';
import 'emotion_picker.dart';

/// Full-screen editor of one module (ego state, CBT chain or a template) of a saved record.
class ModuleScreen extends StatefulWidget {
  const ModuleScreen({
    super.key,
    required this.store,
    required this.record,
    required this.module,
    this.home = false,
  });

  final DiaryStore store;

  /// Working copy of the record; it is saved when the screen closes.
  final Record record;
  final ModuleDef module;

  /// True for a new note started from the main screen: all parts are edited and an empty note is dropped.
  final bool home;

  @override
  State<ModuleScreen> createState() => _ModuleScreenState();
}

class _ModuleScreenState extends State<ModuleScreen> {
  Record get _r => widget.record;

  Future<void> _save() async {
    final navigator = Navigator.of(context);
    if (widget.home) {
      if (!hasAnyData(widget.module, _r.modules[widget.module.key])) {
        navigator.pop();
        return;
      }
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
      } else {
        _r.emotions[replace] = EmotionRef.of(picked);
      }
    });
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
          showQuote: true,
          work: !widget.home,
          all: widget.home,
          onChanged: () => setState(() {}),
          onPickEmotion: _pick,
          onReplaceEmotion: (i) => _pick(replace: i),
        ),
        if (widget.home) ...[
          const SizedBox(height: 18),
          WorkCheck(value: _r.work, onChanged: (v) => setState(() => _r.work = v)),
        ],
      ],
    );
  }
}
