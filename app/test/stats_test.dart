import 'package:emotion_app/data/emotions.dart';
import 'package:emotion_app/models/record.dart';
import 'package:emotion_app/services/stats.dart';
import 'package:flutter_test/flutter_test.dart';

Record _rec({
  List<String> emotions = const [],
  List<String> tags = const [],
  bool work = false,
  RecordKind kind = RecordKind.situation,
  DateTime? ts,
  String? ego,
  List<String> where = const [],
}) {
  return Record(
    kind: kind,
    ts: ts,
    tags: [...tags],
    work: work,
    title: 't',
    emotions: [for (final n in emotions) EmotionRef.of(emotionByName(n)!)],
    modules: ego == null
        ? {}
        : {
            'ego': {
              'self': {'state': ego},
            },
          },
    attrs: {'act': [], 'who': [], 'where': [...where]},
  );
}

void main() {
  final now = DateTime(2025, 6, 15, 12);

  test('summary counts records, situations, emotions and work flags', () {
    final s = Stats([
      _rec(emotions: ['радість', 'страх'], work: true),
      _rec(emotions: ['радість'], kind: RecordKind.emotion),
    ]).summary;
    expect(s.records, 2);
    expect(s.situations, 1);
    expect(s.emotions, 3);
    expect(s.work, 1);
  });

  test('emotions are sorted by frequency and limited', () {
    final top = Stats([
      _rec(emotions: ['радість']),
      _rec(emotions: ['радість', 'страх']),
      _rec(emotions: ['страх', 'радість']),
    ]).emotions(limit: 1);
    expect(top.single.key, 'радість');
    expect(top.single.n, 3);
  });

  test('ego states and places ignore empty values', () {
    final stats = Stats([
      _rec(ego: 'Дорослий', where: ['Вдома']),
      _rec(ego: 'Дорослий'),
      _rec(),
    ]);
    expect(stats.egoStates().single.n, 2);
    expect(stats.places().single.key, 'Вдома');
  });

  test('within drops records older than the period', () {
    final all = [
      _rec(ts: now.subtract(const Duration(days: 2))),
      _rec(ts: now.subtract(const Duration(days: 40))),
    ];
    expect(Stats.within(all, 7, now: now).records.length, 1);
    expect(Stats.within(all, 0, now: now).records.length, 2);
  });

  test('record survives a json round trip', () {
    final r = _rec(emotions: ['радість'], tags: ['робота'], work: true, ego: 'Дорослий');
    final copy = Record.fromJson(1, r.toJson());
    expect(copy.tags, ['робота']);
    expect(copy.work, isTrue);
    expect(copy.emotions.single.emotion?.name, 'радість');
    expect(copy.modules['ego']?['self']?['state'], 'Дорослий');
  });
}
