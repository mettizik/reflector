import 'package:flutter/material.dart';

import '../data/emotions.dart';
import '../data/modules.dart';
import '../models/record.dart';
import '../services/diary_store.dart';
import '../services/stats.dart';
import '../theme.dart';
import '../util.dart';
import '../widgets/buttons.dart';
import '../widgets/chips.dart';
import '../widgets/record_card.dart';

/// Title block at the top of a tab.
class TabHeader extends StatelessWidget {
  const TabHeader({super.key, required this.title, this.subtitle});

  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 8, 0, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: serif(30, height: 1.2)),
          if (subtitle != null) ...[
            const SizedBox(height: 8),
            Text(subtitle!, style: sans(15, color: t.muted, height: 1.45)),
          ],
        ],
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: Text(text, style: sans(15, color: Tokens.of(context).muted)),
      );
}

class _DayTitle extends StatelessWidget {
  const _DayTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(0, 8, 0, 12),
        child: Text(text, style: serif(20)),
      );
}

/// "Record" tab: entry points and today's records.
class RecordTab extends StatelessWidget {
  const RecordTab({
    super.key,
    required this.store,
    required this.onNewSituation,
    required this.onNewEmotion,
    required this.onOpen,
  });

  final DiaryStore store;
  final VoidCallback onNewSituation;
  final VoidCallback onNewEmotion;
  final void Function(Record) onOpen;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final today = [for (final r in store.records) if (_sameDay(r.ts, now)) r];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const TabHeader(
          title: 'Що сьогодні відбувалося?',
          subtitle: 'Можна записати ситуацію з подробицями або лише емоцію.',
        ),
        PrimaryButton(label: 'Зафіксувати ситуацію', onTap: onNewSituation),
        const SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          child: GhostButton(label: 'Зафіксувати емоцію', onTap: onNewEmotion),
        ),
        const SizedBox(height: 22),
        if (today.isEmpty)
          const _Empty('Сьогодні ще нічого не записано.')
        else ...[
          const _DayTitle('Сьогодні'),
          for (final r in today) RecordCard(record: r, onTap: () => onOpen(r)),
        ],
      ],
    );
  }
}

bool _sameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

/// "Diary" tab: all records grouped by day.
class DiaryTab extends StatelessWidget {
  const DiaryTab({super.key, required this.store, required this.onOpen});

  final DiaryStore store;
  final void Function(Record) onOpen;

  @override
  Widget build(BuildContext context) {
    final items = <Widget>[];
    DateTime? day;
    for (final r in store.records) {
      if (day == null || !_sameDay(day, r.ts)) {
        day = r.ts;
        items.add(_DayTitle(formatDay(r.ts)));
      }
      items.add(RecordCard(record: r, onTap: () => onOpen(r)));
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const TabHeader(title: 'Щоденник', subtitle: 'Усі ситуації за днями.'),
        if (items.isEmpty) const _Empty('Тут з’являться твої ситуації.') else ...items,
      ],
    );
  }
}

/// "Statistics" tab: totals and the most frequent values.
class StatsTab extends StatefulWidget {
  const StatsTab({super.key, required this.store});

  final DiaryStore store;

  @override
  State<StatsTab> createState() => _StatsTabState();
}

class _StatsTabState extends State<StatsTab> {
  static const List<(int, String)> _periods = [(7, '7 днів'), (30, '30 днів'), (0, 'Усе')];

  int _days = 7;

  @override
  Widget build(BuildContext context) {
    final stats = Stats.within(widget.store.records, _days);
    final sum = stats.summary;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const TabHeader(title: 'Статистика'),
        Wrap(
          spacing: 8,
          children: [
            for (final p in _periods)
              PillChip(label: p.$2, on: _days == p.$1, onTap: () => setState(() => _days = p.$1)),
          ],
        ),
        const SizedBox(height: 16),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 2.1,
          children: [
            _StatCard(sum.records, 'записів'),
            _StatCard(sum.situations, 'ситуацій'),
            _StatCard(sum.emotions, 'емоцій зафіксовано'),
            _StatCard(sum.work, 'позначено «пропрацювати»'),
          ],
        ),
        _section('Найчастіші емоції', stats.emotions(), _BarKind.emotion),
        _section('Категорії', stats.tags(), _BarKind.tag),
        _section('Твої его-стани', stats.egoStates(), _BarKind.ego),
        _section('Де це відбувалося', stats.places(), _BarKind.place),
        if (sum.records == 0) const _Empty('За цей період записів немає.'),
      ],
    );
  }

  Widget _section(String title, List<Count> rows, _BarKind kind) {
    if (rows.isEmpty) return const SizedBox.shrink();
    final max = rows.first.n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(0, 26, 0, 12),
          child: Text(title, style: serif(20)),
        ),
        for (final r in rows) _BarRow(row: r, max: max, kind: kind),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard(this.value, this.label);

  final int value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(color: t.surf, borderRadius: BorderRadius.circular(18)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text('$value', style: serif(26, height: 1.1)),
          Text(label, style: sans(12, color: t.muted), maxLines: 2),
        ],
      ),
    );
  }
}

enum _BarKind { emotion, tag, ego, place }

class _BarRow extends StatelessWidget {
  const _BarRow({required this.row, required this.max, required this.kind});

  final Count row;
  final int max;
  final _BarKind kind;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    var hue = 250.0;
    Color? solid;
    var label = row.key;
    switch (kind) {
      case _BarKind.emotion:
        final e = emotionByName(row.key);
        if (e != null) {
          hue = e.hue;
          solid = e.color;
        }
      case _BarKind.tag:
        hue = tagHue(row.key);
        label = '#${row.key}';
      case _BarKind.ego:
        hue = egoStateByName(row.key)?.hue ?? 285;
      case _BarKind.place:
        hue = kWhereHue;
    }
    final fill = solid ?? Tint.of(context, hue).bar;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          SizedBox(
            width: 128,
            child: Row(
              children: [
                if (solid != null)
                  Container(
                    width: 10,
                    height: 10,
                    margin: const EdgeInsets.only(right: 8),
                    decoration: BoxDecoration(shape: BoxShape.circle, color: solid),
                  ),
                Expanded(child: Text(label, style: sans(14, w: 600), maxLines: 1, overflow: TextOverflow.ellipsis)),
              ],
            ),
          ),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(5),
              child: Stack(
                children: [
                  Container(height: 10, color: t.line),
                  FractionallySizedBox(
                    widthFactor: row.n / max,
                    child: Container(height: 10, color: fill),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(
            width: 28,
            child: Text('${row.n}', textAlign: TextAlign.right, style: sans(13, w: 600, color: t.muted)),
          ),
        ],
      ),
    );
  }
}
