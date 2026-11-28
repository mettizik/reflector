import 'package:flutter/material.dart';

import '../data/modules.dart';
import '../models/record.dart';
import '../theme.dart';
import '../util.dart';
import 'chips.dart';
import 'emotion_shape.dart';

/// Diary card of one record.
class RecordCard extends StatelessWidget {
  const RecordCard({super.key, required this.record, required this.onTap});

  final Record record;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    final first = record.emotions.isEmpty ? null : record.emotions.first.emotion;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: t.surf,
        borderRadius: BorderRadius.circular(22),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(width: 6, color: first?.color ?? t.line),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 14, 16, 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (record.isEmotionOnly) ..._emotionLines(t) else _title(),
                        _badges(),
                        Align(
                          alignment: Alignment.centerRight,
                          child: Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text(
                              hm(record.ts.hour, record.ts.minute),
                              style: sans(13, color: t.muted),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _title() => Text(record.title, style: sans(16, w: 600, height: 1.4), maxLines: 4);

  List<Widget> _emotionLines(Tokens t) => [
        for (final ref in record.emotions)
          if (ref.emotion != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                children: [
                  EmotionShape(emotion: ref.emotion!, size: 48),
                  const SizedBox(width: 14),
                  Flexible(child: Text(ref.emotion!.name, style: serif(26, height: 1.15))),
                ],
              ),
            ),
      ];

  Widget _badges() {
    final items = <Widget>[];
    if (record.work) items.add(const TintBadge(label: '★ Пропрацювати', hue: kWorkHue));
    for (final tag in record.tags) {
      items.add(TintBadge(label: '#$tag', hue: tagHue(tag), radius: 10));
    }
    if (!record.isEmotionOnly) {
      for (final ref in record.emotions) {
        final e = ref.emotion;
        if (e != null) items.add(TintBadge(label: e.name, hue: e.hue, dot: e.color));
      }
    }
    for (final m in kModules) {
      final data = record.modules[m.key];
      if (data == null) continue;
      final state = m.key == 'ego' ? egoStateByName(data['self']?['state'] ?? '') : null;
      items.add(
        state != null
            ? TintBadge(label: state.name, hue: state.hue)
            : TintBadge(label: m.short ?? m.title, hue: m.hue),
      );
    }
    if (items.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Wrap(spacing: 6, runSpacing: 6, children: items),
    );
  }
}
