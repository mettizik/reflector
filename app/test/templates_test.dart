import 'dart:math';

import 'package:emotion_app/data/emotions.dart' show ShapeKind;
import 'package:emotion_app/data/modules.dart';
import 'package:emotion_app/models/record.dart';
import 'package:emotion_app/services/module_data.dart';
import 'package:emotion_app/services/record_view.dart';
import 'package:emotion_app/services/templates.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    kCustomModules.clear();
  });

  test('a template becomes a module with one text field per question', () {
    final t = Templates([]);
    final saved = t.upsert(
      title: 'Вдячність',
      questions: [QuestionDraft(null, 'За що дякую?'), QuestionDraft(null, '  '), QuestionDraft(null, 'Кому?')],
    );
    final m = moduleByKey(saved.key);
    expect(m.title, 'Вдячність');
    expect([for (final f in m.parts.single.fields) f.question], ['За що дякую?', 'Кому?']);
    expect(m.parts.single.fields.every((f) => f.type == FieldType.text), isTrue);
  });

  test('editing keeps the keys of kept questions and never reuses a removed key', () {
    final t = Templates([]);
    final first = t.upsert(
      title: 'A',
      questions: [QuestionDraft(null, 'один'), QuestionDraft(null, 'два')],
    );
    final one = first.questions[0];
    final two = first.questions[1];
    final second = t.upsert(
      id: first.id,
      title: 'A',
      questions: [QuestionDraft(two.key, 'два!'), QuestionDraft(null, 'три')],
    );
    expect(second.questions[0].key, two.key);
    expect(second.questions[1].key, isNot(anyOf(one.key, two.key)));
    expect(t.items, hasLength(1));
  });

  test('remove unpublishes the module', () {
    final t = Templates([]);
    final saved = t.upsert(title: 'A', questions: [QuestionDraft(null, 'q')]);
    t.remove(saved.id);
    expect(kCustomModules, isEmpty);
  });

  test('templates survive a save and load and are published again', () async {
    final prefs = await SharedPreferences.getInstance();
    final t = Templates([]);
    t.upsert(title: 'A', questions: [QuestionDraft(null, 'q')]);
    await t.save(prefs);
    kCustomModules.clear();
    final loaded = Templates.load(prefs);
    expect(loaded.items.single.title, 'A');
    expect(kCustomModules, hasLength(1));
  });

  test('a new template gets a look, a free hue when one is left, and keeps it when edited', () {
    final t = Templates([], random: Random(1));
    final a = t.upsert(title: 'A', questions: [QuestionDraft(null, 'q')]);
    final b = t.upsert(title: 'B', questions: [QuestionDraft(null, 'q')]);
    expect(kTagHues, contains(a.look.hue));
    expect(b.look.hue, isNot(a.look.hue));
    final again = t.upsert(id: a.id, title: 'A2', questions: [QuestionDraft(null, 'q')]);
    expect(again.look, a.look);
    final module = moduleByKey(a.key);
    expect(module.hue, a.look.hue);
    expect(module.shape, a.look.shape);
  });

  test('an explicit look wins and survives a save and load', () async {
    final prefs = await SharedPreferences.getInstance();
    final t = Templates([]);
    final saved = t.upsert(
      title: 'A',
      questions: [QuestionDraft(null, 'q')],
      look: (hue: 215.0, shape: ShapeKind.clover),
    );
    await t.save(prefs);
    final loaded = Templates.load(prefs).items.single;
    expect(loaded.look, saved.look);
    expect(loaded.look.shape, ShapeKind.clover);
  });

  test('a template stored without a look gets one derived from its id', () {
    final t = NoteTemplate.fromJson({
      'id': 7,
      'title': 'A',
      'qs': <dynamic>[],
      'next': 1,
    });
    expect(t.look, defaultAppearance(7));
    expect(t.work, isTrue);
    expect(t.home, isFalse);
  });

  test('blocks of a template survive a save and load and reach its module', () async {
    final prefs = await SharedPreferences.getInstance();
    final t = Templates([]);
    final saved = t.upsert(
      title: 'A',
      questions: [QuestionDraft(null, 'q')],
      home: true,
      blocks: {kBlockEmotions, 'ego'},
    );
    expect(moduleByKey(saved.key).blocks, {kBlockEmotions, 'ego'});
    await t.save(prefs);
    expect(Templates.load(prefs).items.single.blocks, {kBlockEmotions, 'ego'});
    expect([for (final b in kTemplateBlocks) b.key], [kBlockEmotions, 'ego', 'cbt', kBlockDetails]);
  });

  test('a record remembers the template it was started from', () {
    final r = Record(template: 'tpl3', title: 'x');
    expect(r.copy().template, 'tpl3');
    expect(Record().toJson().containsKey('tpl'), isFalse);
  });

  test('customLook finds the template that holds an answer', () {
    final t = Templates([]);
    final a = t.upsert(title: 'A', questions: [QuestionDraft(null, 'q')]);
    final b = t.upsert(title: 'B', questions: [QuestionDraft(null, 'q')]);
    final r = Record(modules: {
      b.key: {
        'main': {b.questions.single.key: 'так'},
      },
      a.key: {
        'main': {a.questions.single.key: '  '},
      },
    });
    expect(customLook(r)?.key, b.key);
    expect(customLook(Record()), isNull);
  });

  test('answers of a custom module are shown in the view and kept when the template is gone', () {
    final t = Templates([]);
    final saved = t.upsert(title: 'A', questions: [QuestionDraft(null, 'q')]);
    final key = saved.questions.single.key;
    final r = Record(modules: {
      saved.key: {
        'main': {key: 'відповідь'},
      },
    });
    expect(viewSections(r).single.parts.single.entries.single.answer, 'відповідь');
    t.remove(saved.id);
    cleanRecordModules(r);
    expect(r.modules.containsKey(saved.key), isTrue);
    expect(viewSections(r), isEmpty);
  });
}
