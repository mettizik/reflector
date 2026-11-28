import '../models/record.dart';

/// A value with the number of records it occurs in.
class Count {
  const Count(this.key, this.n);

  final String key;
  final int n;
}

/// Totals shown on the statistics tab.
class Summary {
  const Summary({
    required this.records,
    required this.situations,
    required this.emotions,
    required this.work,
  });

  final int records;
  final int situations;
  final int emotions;
  final int work;
}

/// Aggregations over a list of records.
class Stats {
  Stats(this.records);

  final List<Record> records;

  /// Records no older than [days] days; all of them when [days] is 0.
  factory Stats.within(List<Record> all, int days, {DateTime? now}) {
    if (days <= 0) return Stats(all);
    final cutoff = (now ?? DateTime.now()).subtract(Duration(days: days));
    return Stats([for (final r in all) if (!r.ts.isBefore(cutoff)) r]);
  }

  List<Record> get situations => [for (final r in records) if (!r.isEmotionOnly) r];

  Summary get summary => Summary(
        records: records.length,
        situations: situations.length,
        emotions: records.fold(0, (n, r) => n + r.emotions.length),
        work: records.where((r) => r.work).length,
      );

  /// Counts the values produced by [pick], most frequent first.
  static List<Count> countBy(Iterable<Record> list, Iterable<String?> Function(Record) pick) {
    final m = <String, int>{};
    for (final r in list) {
      for (final k in pick(r)) {
        if (k != null && k.isNotEmpty) m[k] = (m[k] ?? 0) + 1;
      }
    }
    final out = [for (final e in m.entries) Count(e.key, e.value)];
    out.sort((a, b) => b.n.compareTo(a.n));
    return out;
  }

  List<Count> emotions({int limit = 7}) => _top(
        countBy(records, (r) => r.emotions.map((x) => x.emotion?.name)),
        limit,
      );

  List<Count> tags({int limit = 7}) => _top(countBy(records, (r) => r.tags), limit);

  List<Count> egoStates() => countBy(
        situations,
        (r) => [r.modules['ego']?['self']?['state']],
      );

  List<Count> places({int limit = 6}) =>
      _top(countBy(records, (r) => r.attrs['where'] ?? const []), limit);

  static List<Count> _top(List<Count> l, int limit) => l.length > limit ? l.sublist(0, limit) : l;
}
