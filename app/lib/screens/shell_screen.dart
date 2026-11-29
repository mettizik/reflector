import 'package:flutter/material.dart';

import '../models/record.dart';
import '../services/diary_store.dart';
import '../services/settings.dart';
import '../theme.dart';
import '../widgets/buttons.dart';
import '../widgets/glass.dart';
import 'emotion_picker.dart';
import 'record_flow.dart';
import 'settings_screen.dart';
import 'tabs.dart';

/// Opens the standalone emotion flow: pick a word, then the details stage.
Future<void> startEmotionRecord(BuildContext context, DiaryStore store) async {
  final navigator = Navigator.of(context);
  final picked = await pickEmotion(context);
  if (picked == null) return;
  final record = Record(kind: RecordKind.emotion, emotions: [EmotionRef.of(picked)]);
  await navigator.push(
    MaterialPageRoute<void>(
      builder: (_) => RecordFlow(store: store, record: record, create: true),
    ),
  );
}

/// Main screen: three swipeable tabs under floating header buttons and a floating icon navigation.
class ShellScreen extends StatefulWidget {
  const ShellScreen({super.key, required this.store, required this.settings});

  final DiaryStore store;
  final AppSettings settings;

  @override
  State<ShellScreen> createState() => _ShellScreenState();
}

class _ShellScreenState extends State<ShellScreen> {
  static const List<(IconData, String)> _tabs = [
    (Icons.add_circle_outline_rounded, 'Записати'),
    (Icons.calendar_month_outlined, 'Щоденник'),
    (Icons.show_chart_rounded, 'Статистика'),
  ];

  final PageController _pages = PageController();
  int _tab = 0;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _selectTab(int i) {
    _pages.animateToPage(i, duration: const Duration(milliseconds: 260), curve: Curves.easeOutCubic);
  }

  void _open(Record r) {
    final copy = r.copy();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => RecordFlow(store: widget.store, record: copy, create: false),
      ),
    );
  }

  void _newSituation() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => RecordFlow(store: widget.store, record: Record(), create: true),
      ),
    );
  }

  void _toggleTheme() {
    final dark = Theme.of(context).brightness == Brightness.dark;
    widget.settings.setTheme(dark ? ThemeMode.light : ThemeMode.dark);
  }

  Widget _page(int i, EdgeInsets pad) => _KeepAlive(
        child: ListenableBuilder(
          listenable: widget.store,
          builder: (context, _) => SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(20, i == 0 ? 0 : pad.top + 76, 20, pad.bottom + 120),
            child: switch (i) {
              0 => RecordTab(store: widget.store, onNewSituation: _newSituation, onOpen: _open),
              1 => DiaryTab(store: widget.store, onOpen: _open),
              _ => StatsTab(store: widget.store),
            },
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final pad = MediaQuery.paddingOf(context);
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Backdrop(
        child: Stack(
          children: [
            Positioned.fill(
              child: PageView(
                controller: _pages,
                onPageChanged: (i) => setState(() => _tab = i),
                children: [for (var i = 0; i < _tabs.length; i++) _page(i, pad)],
              ),
            ),
            Positioned(
              right: 14,
              top: pad.top + 12,
              child: Row(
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
            Positioned(
              left: 0,
              right: 0,
              bottom: pad.bottom + 12,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < _tabs.length; i++) ...[
                    if (i > 0) const SizedBox(width: 18),
                    GlassCircle(
                      icon: _tabs[i].$1,
                      semanticLabel: _tabs[i].$2,
                      size: Dim.navButton,
                      tinted: _tab == i,
                      onTap: () => _selectTab(i),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Keeps a tab's state (scroll position, filters) while it is swiped off screen.
class _KeepAlive extends StatefulWidget {
  const _KeepAlive({required this.child});

  final Widget child;

  @override
  State<_KeepAlive> createState() => _KeepAliveState();
}

class _KeepAliveState extends State<_KeepAlive> with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return widget.child;
  }
}
