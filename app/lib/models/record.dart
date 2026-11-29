import '../data/emotions.dart';
import '../data/modules.dart' show kCategoriesKey;

/// Emotion attached to a record: stable word id plus axis values at the time of saving.
class EmotionRef {
  const EmotionRef({required this.emotionId, required this.v, required this.e});

  factory EmotionRef.of(Emotion e) => EmotionRef(emotionId: e.id, v: e.v, e: e.e);

  factory EmotionRef.fromJson(Map<String, dynamic> j) => EmotionRef(
        emotionId: j['id'] as int,
        v: (j['v'] as num).toDouble(),
        e: (j['e'] as num).toDouble(),
      );

  final int emotionId;
  final double v;
  final double e;

  Emotion? get emotion => emotionById(emotionId);

  Map<String, dynamic> toJson() => {'id': emotionId, 'v': v, 'e': e};
}

enum RecordKind { situation, emotion }

/// Values of one module: part key -> field key -> text.
typedef ModuleData = Map<String, Map<String, String>>;

/// A diary record: either a situation with optional modules or a standalone emotion.
class Record {
  Record({
    this.id,
    DateTime? ts,
    this.kind = RecordKind.situation,
    this.title = '',
    List<String>? tags,
    this.work = false,
    List<EmotionRef>? emotions,
    Map<String, ModuleData>? modules,
    Map<String, List<String>>? attrs,
    this.template,
  })  : ts = ts ?? DateTime.now(),
        tags = tags ?? [],
        emotions = emotions ?? [],
        modules = modules ?? {},
        attrs = attrs ?? {for (final k in kAttrKeys) k: <String>[]};

  factory Record.fromJson(int id, Map<String, dynamic> j) {
    final rawMods = (j['mods'] as Map<String, dynamic>? ?? {});
    final rawAttrs = (j['attrs'] as Map<String, dynamic>? ?? {});
    return Record(
      id: id,
      ts: DateTime.fromMillisecondsSinceEpoch(j['ts'] as int),
      kind: j['kind'] == 'emotion' ? RecordKind.emotion : RecordKind.situation,
      title: (j['title'] as String?) ?? '',
      tags: ((j['tags'] as List<dynamic>?) ?? []).cast<String>(),
      work: (j['work'] as bool?) ?? false,
      template: j['tpl'] as String?,
      emotions: [
        for (final x in (j['emo'] as List<dynamic>? ?? []))
          EmotionRef.fromJson(x as Map<String, dynamic>),
      ],
      modules: {
        for (final m in rawMods.entries)
          m.key: {
            for (final p in (m.value as Map<String, dynamic>).entries)
              p.key: (p.value as Map<String, dynamic>).map((k, v) => MapEntry(k, v as String)),
          },
      },
      attrs: {
        for (final k in kAttrKeys)
          k: ((rawAttrs[k] as List<dynamic>?) ?? []).cast<String>(),
      },
    );
  }

  static const List<String> kAttrKeys = ['act', 'who', 'where'];

  int? id;
  DateTime ts;
  RecordKind kind;
  String title;
  List<String> tags;
  bool work;

  /// Key of the template this record was started from (a note from the main-screen button).
  String? template;
  List<EmotionRef> emotions;
  Map<String, ModuleData> modules;
  Map<String, List<String>> attrs;

  bool get isEmotionOnly => kind == RecordKind.emotion;

  /// Title shown in lists: the emotion names for standalone emotions.
  String get displayTitle => isEmotionOnly
      ? emotions.map((x) => x.emotion?.name ?? '').where((n) => n.isNotEmpty).join(' + ')
      : title;

  Map<String, dynamic> toJson() => {
        'ts': ts.millisecondsSinceEpoch,
        'kind': isEmotionOnly ? 'emotion' : 'situation',
        'title': title,
        'tags': tags,
        'work': work,
        if (template != null) 'tpl': template,
        'emo': [for (final x in emotions) x.toJson()],
        'mods': modules,
        'attrs': attrs,
      };

  /// Renames [from] to [to] in the category list or in the attribute group [group].
  /// Returns true when the record changed.
  bool relabel(String group, String from, String to) {
    final list = group == kCategoriesKey ? tags : attrs[group];
    final i = list?.indexOf(from) ?? -1;
    if (list == null || i < 0) return false;
    if (list.contains(to)) {
      list.removeAt(i);
    } else {
      list[i] = to;
    }
    return true;
  }

  /// Deep copy used for editing without touching the stored instance.
  Record copy() => Record.fromJson(id ?? 0, toJson())..id = id;
}
