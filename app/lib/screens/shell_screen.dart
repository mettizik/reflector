import 'package:flutter/material.dart';

import '../models/record.dart';
import '../services/diary_store.dart';
import '../services/settings.dart';
import '../theme.dart';
import '../widgets/buttons.dart';
import 'attr_screen.dart';
import 'emotion_picker.dart';
import 'settings_screen.dart';
import 'situation_screen.dart';
import 'tabs.dart';

/// Opens the standalone emotion flow: pick a word, then the details screen.
Future<void> startEmotionRecord(BuildContext context, DiaryStore store) async {
  final navigator = Navigator.of(context);
  final picked = await pickEmotion(context);
  if (picked == null) return;
  final record = Record(kind: RecordKind.emotion, emotions: [EmotionRef.of(picked)]);
  await navigator.push(
    MaterialPageRoute<void>(builder: (_) => AttrScreen(store: store, record: record)),
  );
}

/// Main screen with the three tabs.
class ShellScreen extends StatefulWidget {
  const ShellScreen({super.key, required this.store, required this.settings});

  final DiaryStore store;
  final AppSettings settings;

  @override
  State<ShellScreen> createState() => _ShellScreenState();
}

class _ShellScreenState extends State<ShellScreen> {
  static const List<String> _labels = ['Записати', 'Щоденник', 'Статистика'];

  int _tab = 0;

  void _open(Record r) {
    final copy = r.copy();
    final navigator = Navigator.of(context);
    navigator.push(
      MaterialPageRoute<void>(
        builder: (_) => copy.isEmotionOnly
            ? AttrScreen(store: widget.store, record: copy)
            : SituationScreen(store: widget.store, record: copy),
      ),
    );
  }

  void _newSituation() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SituationScreen(store: widget.store, record: Record()),
      ),
    );
  }

  void _toggleTheme() {
    final dark = Theme.of(context).brightness == Brightness.dark;
    widget.settings.setTheme(dark ? ThemeMode.light : ThemeMode.dark);
  }

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 10, 16, 0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  RoundIconButton(
                    icon: dark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
                    semanticLabel: dark ? 'Світла тема' : 'Темна тема',
                    onTap: _toggleTheme,
                  ),
                  const SizedBox(width: 8),
                  RoundIconButton(
                    icon: Icons.settings_outlined,
                    semanticLabel: 'Налаштування',
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => SettingsScreen(settings: widget.settings, store: widget.store),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListenableBuilder(
                listenable: widget.store,
                builder: (context, _) => SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(22, 4, 22, 24),
                  child: switch (_tab) {
                    0 => RecordTab(
                        store: widget.store,
                        onNewSituation: _newSituation,
                        onNewEmotion: () => startEmotionRecord(context, widget.store),
                        onOpen: _open,
                      ),
                    1 => DiaryTab(store: widget.store, onOpen: _open),
                    _ => StatsTab(store: widget.store),
                  },
                ),
              ),
            ),
            Container(
              decoration: BoxDecoration(
                color: t.surf,
                border: Border(top: BorderSide(color: t.line)),
              ),
              child: Row(
                children: [
                  for (var i = 0; i < _labels.length; i++)
                    Expanded(
                      child: InkWell(
                        onTap: () => setState(() => _tab = i),
                        child: Container(
                          height: 56,
                          alignment: Alignment.center,
                          child: Text(
                            _labels[i],
                            style: sans(14, w: 700, color: _tab == i ? t.accent : t.muted),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
