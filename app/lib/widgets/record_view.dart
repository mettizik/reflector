import 'package:flutter/material.dart';

import '../data/modules.dart';
import '../models/record.dart';
import '../services/record_view.dart';
import '../theme.dart';
import '../util.dart';
import 'chips.dart';
import 'record_editors.dart';

/// Read-only presentation of a saved record.
class RecordView extends StatelessWidget {
  const RecordView({super.key, required this.record});

  final Record record;

  static const String attrsTitle = 'Деталі';
  static const double attrsHue = 200;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    final emotions = [
      for (final x in record.emotions)
        if (x.emotion != null) x.emotion!,
    ];
    final sections = viewSections(record);
    final attrs = viewAttrs(record);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${formatDay(record.ts)}, ${hm(record.ts.hour, record.ts.minute)}',
          style: sans(14, w: 600, color: t.muted),
        ),
        if (emotions.isNotEmpty)
          _gap(
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [for (final e in emotions) EmotionPill(emotion: e, size: ChipSize.large)],
            ),
          ),
        if (!record.isEmotionOnly && record.title.trim().isNotEmpty)
          _gap(Text(record.title, style: serif(20, w: 400, height: 1.45)), top: 18),
        if (record.tags.isNotEmpty)
          _gap(
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [for (final tag in record.tags) TagPill(name: tag, hue: tagHue(tag))],
            ),
          ),
        if (record.work) _gap(const TintBadge(label: '★ Пропрацювати', hue: kWorkHue)),
        const SizedBox(height: 22),
        for (final s in sections) _section(context, s),
        if (attrs.isNotEmpty) _attrs(context, attrs),
      ],
    );
  }

  Widget _gap(Widget child, {double top = 14}) => Padding(padding: EdgeInsets.only(top: top), child: child);

  Widget _section(BuildContext context, ViewSection s) {
    final t = Tokens.of(context);
    final tint = Tint.of(context, s.module.hue);
    return TintCard(
      hue: s.module.hue,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(s.module.title, style: sans(16, w: 700, color: tint.fg)),
          for (final p in s.parts) ...[
            if (p.label != null) ...[
              const SizedBox(height: 14),
              Text(p.label!, style: serif(18)),
            ],
            for (final e in p.entries) ...[
              const SizedBox(height: 12),
              Text(e.question, style: sans(13, w: 600, color: t.muted, height: 1.4)),
              const SizedBox(height: 4),
              if (e.hue != null)
                Align(alignment: Alignment.centerLeft, child: RemovablePill(label: e.answer, hue: e.hue!))
              else
                Text(e.answer, style: sans(15, w: 600, height: 1.45)),
            ],
          ],
        ],
      ),
    );
  }

  Widget _attrs(BuildContext context, List<(AttrGroup, List<String>)> attrs) {
    final t = Tokens.of(context);
    final tint = Tint.of(context, attrsHue);
    return TintCard(
      hue: attrsHue,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(attrsTitle, style: sans(16, w: 700, color: tint.fg)),
          for (final (group, values) in attrs) ...[
            const SizedBox(height: 12),
            Text(group.title, style: sans(13, w: 600, color: t.muted)),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [for (final v in values) RemovablePill(label: v, hue: group.hue)],
            ),
          ],
        ],
      ),
    );
  }
}
