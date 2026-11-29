import 'package:flutter/material.dart';

import '../data/modules.dart';
import '../models/record.dart';
import '../services/diary_store.dart';
import '../services/features.dart';
import '../services/record_commit.dart';
import '../services/settings.dart';
import '../theme.dart';
import '../widgets/buttons.dart';
import '../widgets/glass.dart';
import 'emotion_picker.dart';
import 'module_screen.dart';
import 'record_flow.dart';
import 'settings_screen.dart';
import 'tabs.dart';
import 'work_tab.dart';

/// Opens the standalone emotion flow: pick a word, then the details stage (when enabled).
Future<void> startEmotionRecord(BuildContext context, DiaryStore store, AppSettings settings) async {
  final navigator = Navigator.of(context);
  final picked = await pickEmotion(context);
  if (picked == null) return;
  final record = Record(kind: RecordKind.emotion, emotions: [EmotionRef.of(picked)]);
  if (!settings.features.has(Feature.details)) {
    await commitRecord(store, record);
    return;
  }
  await navigator.push(
    MaterialPageRoute<void>(
      builder: (_) => RecordFlow(store: store, settings: settings, record: record, create: true),
    ),
  );
}

/// Tabs of the main screen; the work tab is hidden when there is nothing to work with.
enum _Tab {
  record(Icons.add_circle_outline_rounded, 'Записати'),
  diary(Icons.calendar_month_outlined, 'Щоденник'),
  work(Icons.self_improvement_outlined, 'Опрацювання'),
  stats(Icons.show_chart_rounded, 'Статистика');

  const _Tab(this.icon, this.label);

  final IconData icon;
  final String label;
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
  List<_Tab> get _tabs => [
        for (final t in _Tab.values)
          if (t != _Tab.work || widget.settings.features.workModules.isNotEmpty) t,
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
        builder: (_) => RecordFlow(
          store: widget.store,
          settings: widget.settings,
          record: copy,
          create: false,
        ),
      ),
    );
  }

  void _openHome(ModuleDef m) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ModuleScreen(
          store: widget.store,
          settings: widget.settings,
          record: Record(template: m.key),
          module: m,
          home: true,
        ),
      ),
    );
  }

  void _openModule(Record r, ModuleDef m) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ModuleScreen(
          store: widget.store,
          settings: widget.settings,
          record: r.copy(),
          module: m,
        ),
      ),
    );
  }

  void _newSituation() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => RecordFlow(
          store: widget.store,
          settings: widget.settings,
          record: Record(),
          create: true,
        ),
      ),
    );
  }

  void _toggleTheme() {
    final dark = Theme.of(context).brightness == Brightness.dark;
    widget.settings.setTheme(dark ? ThemeMode.light : ThemeMode.dark);
  }

  Widget _page(_Tab tab, EdgeInsets pad) => _KeepAlive(
        child: ListenableBuilder(
          listenable: widget.store,
          builder: (context, _) => SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(20, tab == _Tab.record ? 0 : pad.top + 76, 20, pad.bottom + 120),
            child: switch (tab) {
              _Tab.record => RecordTab(
                  store: widget.store,
                  onNewSituation: _newSituation,
                  onOpen: _open,
                  modules: widget.settings.features.homeModules,
                  onOpenModule: _openHome,
                ),
              _Tab.diary => DiaryTab(store: widget.store, onOpen: _open),
              _Tab.work => WorkTab(
                  store: widget.store,
                  settings: widget.settings,
                  onOpen: _open,
                  onOpenModule: _openModule,
                ),
              _Tab.stats => StatsTab(store: widget.store),
            },
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final pad = MediaQuery.paddingOf(context);
    final tabs = _tabs;
    if (_tab >= tabs.length) {
      _tab = tabs.length - 1;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_pages.hasClients) _pages.jumpToPage(_tab);
      });
    }
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Backdrop(
        child: Stack(
          children: [
            Positioned.fill(
              child: PageView(
                controller: _pages,
                onPageChanged: (i) => setState(() => _tab = i),
                children: [for (final t in tabs) _page(t, pad)],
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
                  for (var i = 0; i < tabs.length; i++) ...[
                    if (i > 0) const SizedBox(width: 18),
                    GlassCircle(
                      icon: tabs[i].icon,
                      semanticLabel: tabs[i].label,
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
