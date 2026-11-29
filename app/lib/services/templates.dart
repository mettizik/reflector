import 'dart:convert';
import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';

import '../data/emotions.dart' show ShapeKind;
import '../data/modules.dart';

const String _prefsKey = 'templates';
const String kTemplateKeyPrefix = 'tpl';
const int kMaxTemplateQuestions = 12;
const int kMaxTemplateTitle = 30;
const int kMaxQuestionLength = 120;

/// Built-in blocks a template can add to its note, in display order.
final List<({String key, String title, double hue})> kTemplateBlocks = [
  (key: kBlockEmotions, title: 'Емоції', hue: kEmotionHue),
  (key: 'ego', title: 'Его-стан', hue: moduleByKey('ego').hue),
  (key: 'cbt', title: 'Ланцюжок КПТ', hue: moduleByKey('cbt').hue),
  (key: kBlockDetails, title: 'Деталі', hue: kDetailsHue),
];

/// Colour hue and shape that make a template recognisable.
typedef Appearance = ({double hue, ShapeKind shape});

/// Appearance of a template stored without one: derived from its id.
Appearance defaultAppearance(int id) => (
      hue: kTagHues[id % kTagHues.length],
      shape: ShapeKind.values[id % ShapeKind.values.length],
    );

/// One question of a template; the key stays the same when the text changes.
class TemplateQuestion {
  const TemplateQuestion(this.key, this.text);

  factory TemplateQuestion.fromJson(Map<String, dynamic> j) =>
      TemplateQuestion(j['k'] as String, j['q'] as String);

  final String key;
  final String text;

  Map<String, dynamic> toJson() => {'k': key, 'q': text};
}

/// A user-made note template: a title, free-text questions, a look and the places it is shown.
class NoteTemplate {
  const NoteTemplate({
    required this.id,
    required this.title,
    required this.questions,
    required this.nextQuestion,
    required this.look,
    this.situation = false,
    this.work = true,
    this.home = false,
    this.blocks = const {},
  });

  factory NoteTemplate.fromJson(Map<String, dynamic> j) {
    final id = j['id'] as int;
    final fallback = defaultAppearance(id);
    final shape = j['shape'] as int?;
    return NoteTemplate(
      id: id,
      title: j['title'] as String,
      questions: [
        for (final q in j['qs'] as List<dynamic>) TemplateQuestion.fromJson(q as Map<String, dynamic>),
      ],
      nextQuestion: j['next'] as int,
      look: (
        hue: (j['hue'] as num?)?.toDouble() ?? fallback.hue,
        shape: shape == null ? fallback.shape : ShapeKind.values[shape],
      ),
      situation: (j['sit'] as bool?) ?? false,
      work: (j['work'] as bool?) ?? true,
      home: (j['home'] as bool?) ?? false,
      blocks: {...((j['blocks'] as List<dynamic>?) ?? const <dynamic>[]).cast<String>()},
    );
  }

  final int id;
  final String title;
  final List<TemplateQuestion> questions;

  /// Counter for question keys: a removed question's key is never reused.
  final int nextQuestion;

  final Appearance look;

  /// Where the template is filled: in the situation, on the work screen, or in both.
  final bool situation;
  final bool work;

  /// Whether the template also has a button on the main screen.
  final bool home;

  /// Built-in blocks (keys from [kTemplateBlocks]) added to a note started from the main screen.
  final Set<String> blocks;

  String get key => '$kTemplateKeyPrefix$id';

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'qs': [for (final q in questions) q.toJson()],
        'next': nextQuestion,
        'hue': look.hue,
        'shape': look.shape.index,
        'sit': situation,
        'work': work,
        'home': home,
        'blocks': blocks.toList(),
      };

  /// The template as a module that behaves like the built-in ones.
  ModuleDef toModule() => ModuleDef(
        key: key,
        title: title,
        description: '',
        hue: look.hue,
        shape: look.shape,
        home: home,
        blocks: blocks,
        parts: [
          PartDef('main', title, inSituation: situation, inWork: work, [
            for (final q in questions) FieldDef(q.key, FieldType.text, q.text),
          ]),
        ],
      );
}

/// A question being edited; [key] is null until it is saved for the first time.
class QuestionDraft {
  QuestionDraft(this.key, this.text);

  final String? key;
  String text;
}

/// The user's templates; they are also published to [kCustomModules].
class Templates {
  Templates(List<NoteTemplate> items, {Random? random})
      : _items = [...items],
        _random = random ?? Random() {
    _publish();
  }

  final List<NoteTemplate> _items;
  final Random _random;

  List<NoteTemplate> get items => List.unmodifiable(_items);

  /// A random look; the hue avoids the ones already taken while free ones remain.
  Appearance randomAppearance() {
    final used = {for (final t in _items) t.look.hue};
    final free = [for (final h in kTagHues) if (!used.contains(h)) h];
    final hues = free.isEmpty ? kTagHues : free;
    return (
      hue: hues[_random.nextInt(hues.length)],
      shape: ShapeKind.values[_random.nextInt(ShapeKind.values.length)],
    );
  }

  /// Saves a template with [title] and [questions] (empty ones are dropped). Questions that
  /// carry a key keep it, so their answers stay attached; with an unknown [id] a template is
  /// created. Without a [look] a new template gets a random one and an old one keeps its own.
  NoteTemplate upsert({
    int? id,
    required String title,
    required List<QuestionDraft> questions,
    Appearance? look,
    bool situation = false,
    bool work = true,
    bool home = false,
    Set<String> blocks = const {},
  }) {
    final index = _items.indexWhere((t) => t.id == id);
    final old = index < 0 ? null : _items[index];
    var next = old?.nextQuestion ?? 1;
    final built = [
      for (final q in questions)
        if (q.text.trim().isNotEmpty) TemplateQuestion(q.key ?? 'q${next++}', q.text.trim()),
    ];
    final saved = NoteTemplate(
      id: old?.id ?? _nextId(),
      title: title.trim(),
      questions: built,
      nextQuestion: next,
      look: look ?? old?.look ?? randomAppearance(),
      situation: situation,
      work: work,
      home: home,
      blocks: blocks,
    );
    if (index < 0) {
      _items.add(saved);
    } else {
      _items[index] = saved;
    }
    _publish();
    return saved;
  }

  void remove(int id) {
    _items.removeWhere((t) => t.id == id);
    _publish();
  }

  int _nextId() => _items.fold(0, (m, t) => t.id > m ? t.id : m) + 1;

  void _publish() {
    kCustomModules
      ..clear()
      ..addAll([for (final t in _items) t.toModule()]);
  }

  static Templates load(SharedPreferences prefs) {
    final raw = prefs.getString(_prefsKey);
    if (raw == null) return Templates([]);
    return Templates([
      for (final j in jsonDecode(raw) as List<dynamic>)
        NoteTemplate.fromJson(j as Map<String, dynamic>),
    ]);
  }

  Future<void> save(SharedPreferences prefs) =>
      prefs.setString(_prefsKey, jsonEncode([for (final t in _items) t.toJson()]));
}
