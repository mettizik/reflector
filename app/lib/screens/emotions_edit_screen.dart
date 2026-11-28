import 'package:flutter/material.dart';

import '../data/modules.dart';
import '../models/record.dart';
import '../widgets/buttons.dart';
import '../widgets/chips.dart';
import '../widgets/screen_scaffold.dart';
import 'emotion_picker.dart';

/// Edit screen of the emotions of a situation. Pops with the new list, or null when left without saving.
class EmotionsEditScreen extends StatefulWidget {
  const EmotionsEditScreen({super.key, required this.emotions});

  final List<EmotionRef> emotions;

  @override
  State<EmotionsEditScreen> createState() => _EmotionsEditScreenState();
}

class _EmotionsEditScreenState extends State<EmotionsEditScreen> {
  late final List<EmotionRef> _list = [...widget.emotions];

  Future<void> _add() async {
    final picked = await pickEmotion(context, pickedIds: {for (final x in _list) x.emotionId});
    if (picked != null) setState(() => _list.add(EmotionRef.of(picked)));
  }

  @override
  Widget build(BuildContext context) {
    return ScreenScaffold(
      title: 'Емоції',
      badge: 'Редагування',
      onBack: () => Navigator.pop(context),
      footer: PrimaryButton(
        label: 'Зберегти зміни',
        onTap: () => Navigator.pop(context, _list),
      ),
      children: [
        const HelpText('До двох емоцій. Прибери ті, що не підходять, або додай іншу.'),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (var i = 0; i < _list.length; i++)
              if (_list[i].emotion != null)
                EmotionPill(
                  emotion: _list[i].emotion!,
                  onRemove: () => setState(() => _list.removeAt(i)),
                ),
            if (_list.length < kMaxEmotions) AddPill(label: '＋ додати емоцію', onTap: _add),
          ],
        ),
      ],
    );
  }
}
