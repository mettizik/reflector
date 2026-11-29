import 'package:flutter/material.dart';

import '../data/emotions.dart';
import '../data/modules.dart';
import '../models/record.dart';
import '../services/module_data.dart';
import '../theme.dart';
import '../util.dart';
import 'chips.dart';
import 'emotion_shape.dart';
import 'glass.dart';

/// Diary card of one record: tinted by its emotions, with the emotion shapes on the right.
class RecordCard extends StatelessWidget {
  const RecordCard({super.key, required this.record, required this.onTap});

  final Record record;
  final VoidCallback onTap;

  List<Emotion> get _emotions => [
        for (final r in record.emotions)
          if (r.emotion != null) r.emotion!,
      ];

  @override
  Widget build(BuildContext context) {
    final emotions = _emotions;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: emotions.isEmpty ? _plain(context) : _tinted(context, emotions),
    );
  }

  Widget _plain(BuildContext context) {
    final t = Tokens.of(context);
    return Glass(
      radius: Dim.rCard,
      onTap: onTap,
      padding: const EdgeInsets.fromLTRB(20, 16, 18, 14),
      child: SizedBox(
        width: double.infinity,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(record.title, style: sans(16, w: 600, height: 1.4), maxLines: 4),
            if (record.tags.isNotEmpty) _tags(t),
            _badges(),
            _time(t),
          ],
        ),
      ),
    );
  }

  Widget _tinted(BuildContext context, List<Emotion> emotions) {
    final t = Tokens.of(context);
    final first = emotions.first;
    final second = emotions.length > 1 ? emotions[1] : first;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 116),
        padding: const EdgeInsets.fromLTRB(24, 20, 14, 20),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(Dim.rCard),
          border: Border.all(color: t.edge),
          gradient: LinearGradient(
            begin: const Alignment(-1, -0.3),
            end: const Alignment(1, 0.3),
            colors: [
              withAlphaF(first.color, t.namePct > 0.7 ? 0.13 : 0.16),
              withAlphaF(second.color, 0.30),
            ],
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _names(t, emotions),
                  if (!record.isEmotionOnly && record.title.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 3),
                      child: Text(record.title, style: sans(15, w: 600, height: 1.4), maxLines: 4),
                    ),
                  if (record.tags.isNotEmpty) _tags(t),
                  _badges(),
                  _time(t),
                ],
              ),
            ),
            const SizedBox(width: 12),
            _icon(emotions),
          ],
        ),
      ),
    );
  }

  Widget _names(Tokens t, List<Emotion> emotions) {
    final spans = <InlineSpan>[];
    for (var i = 0; i < emotions.length; i++) {
      if (i > 0) spans.add(TextSpan(text: ' & ', style: sans(17, w: 600, color: t.muted)));
      final e = emotions[i];
      spans.add(TextSpan(
        text: e.name,
        style: sans(17, w: 700, color: Color.lerp(t.ink, e.color, t.namePct)),
      ));
    }
    return Text.rich(TextSpan(children: spans), style: sans(17, w: 700, height: 1.3));
  }

  Widget _icon(List<Emotion> emotions) {
    if (emotions.length < 2) return EmotionShape(emotion: emotions.first, size: 88);
    return SizedBox(
      width: 88,
      height: 88,
      child: Stack(
        children: [
          Positioned(left: 0, top: 0, child: EmotionShape(emotion: emotions[0], size: 64)),
          Positioned(right: 0, bottom: 0, child: EmotionShape(emotion: emotions[1], size: 64)),
        ],
      ),
    );
  }

  Widget _tags(Tokens t) => Padding(
        padding: const EdgeInsets.only(top: 3),
        child: Text(
          record.tags.map((x) => '#$x').join(' • '),
          style: sans(14, color: t.muted, height: 1.4),
        ),
      );

  Widget _time(Tokens t) => Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Text(
          hm(record.ts.hour, record.ts.minute),
          style: sans(13, color: t.muted),
        ),
      );

  Widget _badges() {
    final items = <Widget>[];
    if (record.work) items.add(const TintBadge(label: '★ Пропрацювати', hue: kWorkHue));
    for (final m in kModules) {
      final data = record.modules[m.key];
      if (data == null || cleanModuleData(m, data).isEmpty) continue;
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
