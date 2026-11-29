import 'package:flutter/material.dart';

import '../data/emotions.dart';
import '../data/modules.dart';
import '../models/record.dart';
import '../services/diary_store.dart';
import '../services/record_view.dart';
import '../services/stats.dart';
import '../theme.dart';
import '../util.dart';
import '../widgets/buttons.dart';
import '../widgets/chips.dart';
import '../widgets/emotion_shape.dart';
import '../widgets/record_card.dart';

/// Muted line shown instead of an empty list.
class EmptyNote extends StatelessWidget {
  const EmptyNote(this.text, {super.key});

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

/// "Record" tab: entry points and the latest record.
class RecordTab extends StatelessWidget {
  const RecordTab({
    super.key,
    required this.store,
    required this.onNewSituation,
    required this.onOpen,
    required this.modules,
    required this.onOpenModule,
  });

  final DiaryStore store;
  final VoidCallback onNewSituation;
  final void Function(Record) onOpen;

  /// Templates with a button under "Add record".
  final List<ModuleDef> modules;
  final void Function(ModuleDef) onOpenModule;

  @override
  Widget build(BuildContext context) {
    final latest = store.records.isEmpty ? null : store.records.first;
    final media = MediaQuery.of(context);
    final usable = media.size.height - media.padding.top - media.padding.bottom;
    final gap = ((usable / 3 - Dim.buttonH) / 2).clamp(0.0, double.infinity);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.only(top: media.padding.top + gap),
          child: PrimaryButton(label: 'Додати запис', onTap: onNewSituation),
        ),
        for (final m in modules)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: SecondaryButton(
              label: m.title,
              leading: moduleMark(m, 22),
              expand: true,
              onTap: () => onOpenModule(m),
            ),
          ),
        SizedBox(height: gap),
        if (latest == null)
          const EmptyNote('Записів ще немає.')
        else ...[
          const _DayTitle('Останній запис'),
          RecordCard(record: latest, onTap: () => onOpen(latest)),
        ],
      ],
    );
  }
}

bool _sameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

/// "Diary" tab: a swipeable week strip with a calendar jump and the records of the chosen day.
class DiaryTab extends StatefulWidget {
  const DiaryTab({super.key, required this.store, required this.onOpen});

  final DiaryStore store;
  final void Function(Record) onOpen;

  @override
  State<DiaryTab> createState() => _DiaryTabState();
}

class _DiaryTabState extends State<DiaryTab> {
  static const int _weeks = 520;
  static const List<String> _weekdays = ['Пн', 'Вт', 'Ср', 'Чт', 'Пт', 'Сб', 'Нд'];

  late DateTime _selected = _day(DateTime.now());
  late final PageController _pager = PageController(initialPage: _weeks - 1);

  static DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

  static DateTime _monday(DateTime d) => DateTime(d.year, d.month, d.day - (d.weekday - 1));

  DateTime _weekStart(int page) {
    final m = _monday(DateTime.now());
    return DateTime(m.year, m.month, m.day - 7 * (_weeks - 1 - page));
  }

  int _pageOf(DateTime d) {
    final a = _monday(DateTime.now());
    final b = _monday(d);
    final diff = DateTime.utc(a.year, a.month, a.day).difference(DateTime.utc(b.year, b.month, b.day)).inDays ~/ 7;
    return (_weeks - 1 - diff).clamp(0, _weeks - 1);
  }

  @override
  void dispose() {
    _pager.dispose();
    super.dispose();
  }

  Future<void> _openCalendar() async {
    final now = DateTime.now();
    final d = await showDatePicker(
      context: context,
      initialDate: _selected,
      firstDate: DateTime(2020),
      lastDate: now,
    );
    if (d == null) return;
    setState(() => _selected = _day(d));
    _pager.jumpToPage(_pageOf(d));
  }

  /// Swiping to another week keeps the weekday, never going past today.
  void _onWeek(int page) {
    final start = _weekStart(page);
    var next = DateTime(start.year, start.month, start.day + (_selected.weekday - 1));
    final today = _day(DateTime.now());
    if (next.isAfter(today)) next = today;
    setState(() => _selected = next);
  }

  bool _hasRecords(DateTime d) => widget.store.records.any((r) => _sameDay(r.ts, d));

  /// Colours of the emotions recorded on [d]: up to two distinct ones, newest first.
  List<Color> _dayColors(DateTime d) {
    final seen = <int>{};
    final out = <Color>[];
    for (final r in widget.store.records) {
      if (!_sameDay(r.ts, d)) continue;
      for (final x in r.emotions) {
        final e = x.emotion;
        if (e != null && seen.add(e.id) && out.length < 2) out.add(e.color);
      }
      final template = r.emotions.isEmpty ? customLook(r) : null;
      if (template != null && out.length < 2) out.add(markColor(template.hue));
    }
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final records = [for (final r in widget.store.records) if (_sameDay(r.ts, _selected)) r];
    final today = _day(DateTime.now());
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: SizedBox(
                height: 76,
                child: PageView.builder(
                  controller: _pager,
                  itemCount: _weeks,
                  onPageChanged: _onWeek,
                  itemBuilder: (context, page) {
                    final start = _weekStart(page);
                    return Row(
                      children: [
                        for (var i = 0; i < 7; i++)
                          Expanded(child: _dayCell(DateTime(start.year, start.month, start.day + i), today)),
                      ],
                    );
                  },
                ),
              ),
            ),
            const SizedBox(width: 8),
            RoundIconButton(
              icon: Icons.calendar_month_outlined,
              semanticLabel: 'Відкрити календар',
              onTap: _openCalendar,
            ),
          ],
        ),
        _DayTitle(_sameDay(_selected, today) ? 'Сьогодні' : formatDay(_selected)),
        if (records.isEmpty)
          const EmptyNote('Немає записів за цей день.')
        else
          for (final r in records) RecordCard(record: r, onTap: () => widget.onOpen(r)),
      ],
    );
  }

  Widget _dayCell(DateTime d, DateTime today) {
    final t = Tokens.of(context);
    final on = _sameDay(d, _selected);
    final future = d.isAfter(today);
    final colors = _dayColors(d);
    final tinted = colors.isNotEmpty;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: GestureDetector(
        onTap: future ? null : () => setState(() => _selected = d),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(Dim.rInner),
            color: tinted ? null : (on ? withAlphaF(t.accent, Dim.accentFill) : t.fill),
            gradient: tinted
                ? LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      withAlphaF(colors.first, 0.38),
                      withAlphaF(colors.last, 0.62),
                    ],
                  )
                : null,
            border: Border.all(
              color: on
                  ? (tinted ? withAlphaF(t.ink, 0.7) : withAlphaF(t.accent, 0.5))
                  : (_sameDay(d, today) ? withAlphaF(t.accent, 0.45) : t.edge),
              width: on && tinted ? 2 : 1,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(_weekdays[d.weekday - 1], style: sans(12, w: 600, color: future ? t.line : t.muted)),
              const SizedBox(height: 3),
              Text('${d.day}', style: sans(17, w: 700, color: future ? t.line : t.ink)),
              const SizedBox(height: 4),
              Container(
                width: 5,
                height: 5,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _hasRecords(d) ? (tinted ? colors.first : t.accent) : Colors.transparent,
                ),
              ),
            ],
          ),
        ),
      ),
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
            _StatCard(sum.situations, 'з описом'),
            _StatCard(sum.emotions, 'емоцій зафіксовано'),
            _StatCard(sum.work, 'позначено «пропрацювати»'),
          ],
        ),
        _section('Найчастіші емоції', stats.emotions(), _BarKind.emotion),
        _section('Категорії', stats.tags(), _BarKind.tag),
        _section('Твої его-стани', stats.egoStates(), _BarKind.ego),
        _section('Де це відбувалося', stats.places(), _BarKind.place),
        if (sum.records == 0) const EmptyNote('За цей період записів немає.'),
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
      decoration: BoxDecoration(
        color: t.fill,
        borderRadius: BorderRadius.circular(Dim.rInner),
        border: Border.all(color: t.edge),
      ),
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
