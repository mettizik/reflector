import 'package:flutter/material.dart';

import '../services/settings.dart';
import '../services/templates.dart';
import '../theme.dart';
import '../widgets/buttons.dart';
import '../widgets/chips.dart';
import '../widgets/emotion_shape.dart';
import '../widgets/inputs.dart';

/// Where a template is shown, as a short phrase.
String templatePlacement(NoteTemplate t) => [
      if (t.situation) 'запис',
      if (t.work) 'опрацювання',
      if (t.home) 'головний екран',
    ].join(', ');

/// Builder of one template: a title, a list of questions and where it is shown.

class TemplateEditor extends StatefulWidget {
  const TemplateEditor({super.key, required this.settings, this.template});

  final AppSettings settings;

  /// Template being edited; null creates a new one.
  final NoteTemplate? template;

  @override
  State<TemplateEditor> createState() => _TemplateEditorState();
}

class _TemplateEditorState extends State<TemplateEditor> {
  late String _title = widget.template?.title ?? '';
  late bool _situation = widget.template?.situation ?? false;
  late bool _work = widget.template?.work ?? true;
  late bool _home = widget.template?.home ?? false;
  late final Set<String> _blocks = {...?widget.template?.blocks};
  late Appearance _look = widget.template?.look ?? widget.settings.templates.randomAppearance();
  late final List<QuestionDraft> _questions = [
    for (final q in widget.template?.questions ?? const <TemplateQuestion>[])
      QuestionDraft(q.key, q.text),
    if (widget.template == null) QuestionDraft(null, ''),
  ];

  /// What is still missing before the template can be saved.
  List<String> get _missing => [
        if (_title.trim().isEmpty) 'назву',
        if (!_questions.any((q) => q.text.trim().isNotEmpty)) 'хоча б одне питання',
        if (!(_situation || _work || _home)) 'місце показу',
      ];

  bool get _valid =>
      _title.trim().isNotEmpty &&
      (_situation || _work || _home) &&
      _questions.any((q) => q.text.trim().isNotEmpty);

  Future<void> _save() async {
    final navigator = Navigator.of(context);
    widget.settings.templates.upsert(
      id: widget.template?.id,
      title: _title,
      questions: _questions,
      look: _look,
      situation: _situation,
      work: _work,
      home: _home,
      blocks: _blocks,
    );
    await widget.settings.persist();
    navigator.pop();
  }

  Future<void> _delete() async {
    final navigator = Navigator.of(context);
    if (!await confirm(
      context,
      'Видалити шаблон? Відповіді в записах збережуться, але не показуватимуться.',
    )) {
      return;
    }
    widget.settings.templates.remove(widget.template!.id);
    await widget.settings.persist();
    navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: BackCircle(onTap: () => Navigator.of(context).pop()),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                ShapeMark(kind: _look.shape, color: markColor(_look.hue), size: 40),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    widget.template == null ? 'Новий шаблон' : 'Шаблон',
                    style: serif(30, height: 1.2),
                  ),
                ),
              ],
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: QuietLink(
                label: 'Інший колір і форма',
                onTap: () => setState(() => _look = widget.settings.templates.randomAppearance()),
              ),
            ),
            const SizedBox(height: 18),
            LineField(
              initial: _title,
              hint: 'Назва, наприклад «Вдячність»',
              maxLength: kMaxTemplateTitle,
              onChanged: (v) => setState(() => _title = v),
            ),
            const SizedBox(height: 22),
            Text('Питання', style: sans(15, w: 700, color: t.ink)),
            const SizedBox(height: 10),
            for (final q in _questions)
              Padding(
                key: ObjectKey(q),
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: SoftField(
                        initial: q.text,
                        hint: 'Текст питання',
                        minLines: 1,
                        maxLines: 3,
                        maxLength: kMaxQuestionLength,
                        onChanged: (v) {
                          q.text = v;
                          setState(() {});
                        },
                      ),
                    ),
                    IconButton(
                      tooltip: 'Прибрати питання',
                      onPressed: () => setState(() => _questions.remove(q)),
                      icon: Icon(Icons.close_rounded, color: t.muted),
                    ),
                  ],
                ),
              ),
            if (_questions.length < kMaxTemplateQuestions)
              Align(
                alignment: Alignment.centerLeft,
                child: AddPill(
                  label: '＋ Питання',
                  onTap: () => setState(() => _questions.add(QuestionDraft(null, ''))),
                ),
              ),
            const SizedBox(height: 22),
            Text('Де показувати', style: sans(15, w: 700, color: t.ink)),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: _situation,
              onChanged: (v) => setState(() => _situation = v),
              title: Text('У записі ситуації', style: sans(15, w: 600, color: t.ink)),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: _work,
              onChanged: (v) => setState(() => _work = v),
              title: Text('В «Опрацюванні»', style: sans(15, w: 600, color: t.ink)),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: _home,
              onChanged: (v) => setState(() => _home = v),
              title: Text('Кнопка на головному екрані', style: sans(15, w: 600, color: t.ink)),
              subtitle: Text(
                'Під «Додати запис», відкриває нову нотатку за цим шаблоном.',
                style: sans(13, color: t.muted),
              ),
            ),
            const SizedBox(height: 14),
            Text('Додати до нотатки', style: sans(15, w: 700, color: t.ink)),
            const SizedBox(height: 4),
            Text(
              _home
                  ? 'Вбудовані блоки, які з’являться в нотатці поряд із питаннями шаблону.'
                  : 'Вбудовані блоки з’являються в нотатці, яку відкриває кнопка на головному екрані. '
                      'Увімкни цю кнопку вище.',
              style: sans(13, color: t.muted, height: 1.4),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final b in kTemplateBlocks)
                  PillChip(
                    label: b.title,
                    hue: b.hue,
                    on: _blocks.contains(b.key),
                    onTap: () => setState(
                      () => _blocks.contains(b.key) ? _blocks.remove(b.key) : _blocks.add(b.key),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 22),
            if (!_valid) ...[
              Text(
                'Щоб зберегти, додай ${_missing.join(', ')}.',
                style: sans(13, color: t.muted, height: 1.4),
              ),
              const SizedBox(height: 10),
            ],
            PrimaryButton(label: 'Зберегти', onTap: _valid ? _save : null),
            if (widget.template != null) ...[
              const SizedBox(height: 8),
              Center(child: QuietLink(label: 'Видалити шаблон', onTap: _delete)),
            ],
          ],
        ),
      ),
    );
  }
}
