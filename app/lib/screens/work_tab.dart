import 'package:flutter/material.dart';

import '../data/modules.dart';
import '../models/record.dart';
import '../services/diary_store.dart';
import '../services/module_data.dart';
import '../services/settings.dart';
import '../theme.dart';
import '../widgets/buttons.dart';
import '../widgets/emotion_shape.dart';
import '../widgets/record_card.dart';
import 'tabs.dart';

const String kWorkEmpty =
    'Тут збираються ситуації, до яких хочеться повернутися. Познач запис галочкою «Хочу повернутися до цієї ситуації пізніше».';

/// "Work" tab: situations marked for later, each with a button per enabled module.
class WorkTab extends StatelessWidget {
  const WorkTab({
    super.key,
    required this.store,
    required this.settings,
    required this.onOpen,
    required this.onOpenModule,
  });

  final DiaryStore store;
  final AppSettings settings;
  final void Function(Record) onOpen;
  final void Function(Record, ModuleDef) onOpenModule;

  bool _filled(Record r, ModuleDef m) => hasData(m, r.modules[m.key], work: true);

  Future<void> _done(Record r) {
    r.work = false;
    return store.save(r);
  }

  @override
  Widget build(BuildContext context) {
    final modules = settings.features.workModules;
    final records = [
      for (final r in store.records)
        if (r.work && !r.isEmotionOnly) r,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(0, 8, 0, 12),
          child: Text('Опрацювання', style: serif(20)),
        ),
        if (records.isEmpty) const EmptyNote(kWorkEmpty),
        for (final r in records)
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                RecordCard(record: r, onTap: () => onOpen(r)),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    for (final m in modules)
                      SecondaryButton(
                        size: ButtonSize.small,
                        leading: moduleMark(m, 18),
                        label: '${_filled(r, m) ? '✓ ' : ''}${m.buttonLabel}',
                        onTap: () => onOpenModule(r, m),
                      ),
                    GhostButton(label: 'Опрацьовано', onTap: () => _done(r)),
                  ],
                ),
              ],
            ),
          ),
      ],
    );
  }
}
