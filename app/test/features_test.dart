import 'package:emotion_app/data/modules.dart';
import 'package:emotion_app/models/record.dart';
import 'package:emotion_app/services/features.dart';
import 'package:emotion_app/services/module_data.dart';
import 'package:emotion_app/services/templates.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

List<String> keys(List<ModuleDef> modules) => [for (final m in modules) m.key];

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    kCustomModules.clear();
  });

  test('CBT is off on both screens by default, everything else is on', () {
    final f = Features();
    expect(Feature.values.where((x) => !f.has(x)), [Feature.cbtSituation, Feature.cbtWork]);
    expect(f.steps, [FlowStep.situation, FlowStep.hub, FlowStep.details]);
  });

  test('every screen lists its own switches', () {
    expect(Feature.on(FeatureScreen.work), [Feature.egoWork, Feature.cbtWork]);
    expect(Feature.on(FeatureScreen.situation), contains(Feature.emotions));
  });

  test('the hub stays while emotions or a situation module is on', () {
    final f = Features()..set(Feature.emotions, false);
    expect(f.steps, contains(FlowStep.hub));
    f
      ..set(Feature.egoSituation, false)
      ..set(Feature.details, false);
    expect(f.steps, [FlowStep.situation]);
    f.set(Feature.cbtSituation, true);
    expect(f.steps, contains(FlowStep.hub));
  });

  test('ego state is split between the screens, CBT can be on both', () {
    final ego = moduleByKey('ego');
    expect([for (final p in ego.workParts) p.key], ['wish']);
    expect([for (final p in ego.situationParts) p.key], ['self', 'other']);
    final f = Features();
    expect(keys(f.situationModules), ['ego']);
    expect(keys(f.workModules), ['ego']);
    f
      ..set(Feature.cbtSituation, true)
      ..set(Feature.cbtWork, true);
    expect(keys(f.situationModules), ['ego', 'cbt']);
    expect(keys(f.workModules), ['ego', 'cbt']);
  });

  test('each screen switch works on its own', () {
    final f = Features()..set(Feature.egoSituation, false);
    expect(f.situationModules, isEmpty);
    expect(keys(f.workModules), ['ego']);
    f
      ..set(Feature.egoSituation, true)
      ..set(Feature.egoWork, false);
    expect(keys(f.situationModules), ['ego']);
    expect(f.workModules, isEmpty);
  });

  test('a template appears where its placement says', () {
    final t = Templates([]);
    final both = t.upsert(title: 'A', questions: [QuestionDraft(null, 'q')], situation: true);
    final workOnly = t.upsert(title: 'B', questions: [QuestionDraft(null, 'q')]);
    final situationOnly = t.upsert(
      title: 'C',
      questions: [QuestionDraft(null, 'q')],
      situation: true,
      work: false,
    );
    final f = Features();
    expect(keys(f.situationModules), ['ego', both.key, situationOnly.key]);
    expect(keys(f.workModules), ['ego', both.key, workOnly.key]);
  });

  test('a home template gets a main-screen button and is edited through hasAnyData', () {
    final t = Templates([]);
    final home = t.upsert(
      title: 'Вдячність',
      questions: [QuestionDraft(null, 'q')],
      work: false,
      home: true,
    );
    final f = Features();
    expect(keys(f.homeModules), [home.key]);
    expect(keys(f.situationModules), ['ego']);
    expect(keys(f.workModules), ['ego']);
    final module = moduleByKey(home.key);
    final data = {
      'main': {home.questions.single.key: 'відповідь'},
    };
    expect(hasData(module, data, work: false), isFalse);
    expect(hasAnyData(module, data), isTrue);
    expect(moduleSummary(module, data, all: true), 'відповідь');
    expect(moduleSummary(module, data), '');
  });

  test('hasData looks only at the requested kind of parts', () {
    final ego = moduleByKey('ego');
    final data = {
      'self': {'state': 'Дорослий'},
      'wish': {'state': ''},
    };
    expect(hasData(ego, data, work: false), isTrue);
    expect(hasData(ego, data, work: true), isFalse);
    expect(hasData(ego, null, work: false), isFalse);
  });

  test('moduleSummary ignores the work part', () {
    final ego = moduleByKey('ego');
    final r = Record(modules: {
      'ego': {
        'self': {'state': 'Дорослий'},
        'wish': {'state': 'Вільний дитячий'},
      },
    });
    expect(moduleSummary(ego, r.modules['ego']!), 'Дорослий');
  });

  test('switches survive a save and load', () async {
    final prefs = await SharedPreferences.getInstance();
    await (Features()
          ..set(Feature.egoSituation, false)
          ..set(Feature.cbtWork, true))
        .save(prefs);
    final loaded = Features.load(prefs);
    expect(loaded.has(Feature.egoSituation), isFalse);
    expect(loaded.has(Feature.cbtWork), isTrue);
    expect(loaded.has(Feature.emotions), isTrue);
  });

  test('a fresh install loads the default switches', () async {
    final loaded = Features.load(await SharedPreferences.getInstance());
    expect(loaded.has(Feature.cbtWork), isFalse);
    expect(loaded.has(Feature.egoWork), isTrue);
  });
}
