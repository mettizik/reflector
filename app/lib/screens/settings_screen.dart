import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/modules.dart';
import '../services/diary_store.dart';
import '../services/features.dart';
import '../services/notifications.dart';
import '../services/settings.dart';
import '../theme.dart';
import '../util.dart';
import '../version.dart';
import '../widgets/buttons.dart';
import '../widgets/emotion_shape.dart';
import 'catalog_screen.dart';
import 'template_editor.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, required this.settings, required this.store});

  final AppSettings settings;
  final DiaryStore store;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  AppSettings get _s => widget.settings;

  void _snack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _apply() async {
    await _s.save();
    await NotificationService.reschedule(_s);
  }

  Future<void> _toggleMaster(bool on) async {
    if (on) {
      final ok = await NotificationService.requestPermission();
      if (!ok) {
        _snack('Дозвіл на сповіщення не надано. Його можна ввімкнути в налаштуваннях Android.');
        return;
      }
    }
    setState(() => _s.notificationsOn = on);
    await _apply();
  }

  Future<void> _toggleWindow(PingWindow w, bool on) async {
    setState(() => w.enabled = on);
    await _apply();
  }

  Future<TimeOfDay?> _pick(int minutes, String help) {
    return showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60),
      helpText: help,
      builder: (c, child) => MediaQuery(
        data: MediaQuery.of(c).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
  }

  Future<void> _editRange(PingWindow w) async {
    final start = await _pick(w.startMin, '${w.title}: початок вікна');
    if (start == null || !mounted) return;
    final end = await _pick(w.endMin, '${w.title}: кінець вікна');
    if (end == null || !mounted) return;
    final s = start.hour * 60 + start.minute;
    final e = end.hour * 60 + end.minute;
    if (e <= s) {
      _snack('Кінець вікна має бути пізніше за початок.');
      return;
    }
    setState(() {
      w.startMin = s;
      w.endMin = e;
    });
    await _apply();
  }

  Future<void> _toggleFeature(Feature f, bool on) async {
    setState(() => _s.features.set(f, on));
    await _s.persist();
  }

  void _open(Widget screen) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen)).then((_) {
      if (mounted) setState(() {});
    });
  }

  Future<void> _copyBuild() async {
    await Clipboard.setData(ClipboardData(text: buildLabel()));
    _snack('Ідентифікатор збірки скопійовано.');
  }

  Future<void> _deleteAll() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text('Видалити всі записи?', style: sans(18, w: 700)),
        content: const Text('Відновити їх буде неможливо.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(c).pop(false),
            child: const Text('Скасувати'),
          ),
          TextButton(
            onPressed: () => Navigator.of(c).pop(true),
            child: const Text('Видалити'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await widget.store.deleteAll();
    _snack('Усі записи видалено.');
  }

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: BackCircle(onTap: () => Navigator.of(context).pop()),
            ),
            const SizedBox(height: 18),
            Text('Налаштування', style: serif(30, height: 1.2)),
            const SizedBox(height: 22),
            _card(
              t,
              child: SwitchListTile(
                value: _s.notificationsOn,
                onChanged: _toggleMaster,
                title: Text('Нагадування', style: sans(16, w: 700, color: t.ink)),
                subtitle: Text(
                  'Одне сповіщення у випадковий момент усередині кожного вікна.',
                  style: sans(13, color: t.muted, height: 1.4),
                ),
              ),
            ),
            if (_s.notificationsOn) ...[
              const SizedBox(height: 12),
              _card(
                t,
                child: Column(
                  children: [
                    for (final w in _s.windows)
                      ListTile(
                        onTap: () => _editRange(w),
                        title: Text(w.title, style: sans(16, w: 700, color: t.ink)),
                        subtitle: Text(
                          '${minutesToHm(w.startMin)} – ${minutesToHm(w.endMin)}',
                          style: sans(14, color: t.muted),
                        ),
                        trailing: Switch(
                          value: w.enabled,
                          onChanged: (v) => _toggleWindow(w, v),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Торкнись вікна, щоб змінити час. Android може зсунути сповіщення на кілька хвилин, щоб економити батарею.',
                style: sans(13, color: t.muted, height: 1.45),
              ),
              const SizedBox(height: 6),
              QuietLink(
                label: 'Надіслати пробне сповіщення',
                onTap: NotificationService.showTest,
              ),
            ],
            const SizedBox(height: 22),
            for (final screen in FeatureScreen.values) ...[
              _heading(screen.title, t),
              _card(
                t,
                child: Column(
                  children: [
                    for (final f in Feature.on(screen))
                      SwitchListTile(
                        value: _s.features.has(f),
                        onChanged: (v) => _toggleFeature(f, v),
                        title: Text(f.title, style: sans(16, w: 700, color: t.ink)),
                        subtitle: Text(f.description, style: sans(13, color: t.muted, height: 1.4)),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
            ],
            const SizedBox(height: 10),
            Text(
              'Вимкнене зникає з екрана, а вже збережені дані лишаються. Власні шаблони обирають '
              'екран у своїх налаштуваннях. Якщо вимкнути все, запис стане простим нотатником.',
              style: sans(13, color: t.muted, height: 1.45),
            ),
            const SizedBox(height: 22),
            _heading('Власні шаблони', t),
            _card(
              t,
              child: Column(
                children: [
                  for (final tpl in _s.templates.items)
                    ListTile(
                      onTap: () => _open(TemplateEditor(settings: _s, template: tpl)),
                      leading: moduleMark(tpl.toModule(), 28),
                      title: Text(tpl.title, style: sans(16, w: 700, color: t.ink)),
                      subtitle: Text(templatePlacement(tpl), style: sans(13, color: t.muted)),
                      trailing: Icon(Icons.chevron_right_rounded, color: t.muted),
                    ),
                  ListTile(
                    onTap: () => _open(TemplateEditor(settings: _s)),
                    leading: Icon(Icons.add_rounded, color: t.accent),
                    title: Text('Новий шаблон', style: sans(16, w: 700, color: t.accent)),
                    subtitle: Text(
                      'Свої питання для запису, «Опрацювання» чи головного екрана.',
                      style: sans(13, color: t.muted),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            _heading('Списки', t),
            _card(
              t,
              child: Column(
                children: [
                  for (final (key, title) in _lists)
                    ListTile(
                      onTap: () => _open(CatalogScreen(
                        settings: _s,
                        store: widget.store,
                        listKey: key,
                        title: title,
                      )),
                      title: Text(title, style: sans(16, w: 700, color: t.ink)),
                      subtitle: Text(
                        '${_s.catalog.items(key).length} шт.',
                        style: sans(13, color: t.muted),
                      ),
                      trailing: Icon(Icons.chevron_right_rounded, color: t.muted),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            _card(
              t,
              child: Column(
                children: [
                  ListTile(
                    onTap: _deleteAll,
                    title: Text('Видалити всі записи', style: sans(16, w: 700, color: t.ink)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Усі записи зберігаються лише на цьому пристрої.',
              style: sans(13, color: t.muted),
            ),
            const SizedBox(height: 14),
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _copyBuild,
              child: Text(
                'Збірка ${buildLabel()}\nТоркнись, щоб скопіювати',
                style: sans(13, color: t.muted, height: 1.5),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Editable lists: categories first, then every attribute group.
  static final List<(String, String)> _lists = [
    (kCategoriesKey, 'Категорії'),
    for (final g in kAttrGroups) (g.key, g.title),
  ];

  Widget _heading(String text, Tokens t) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 0, 0, 10),
        child: Text(text, style: sans(15, w: 700, color: t.muted)),
      );

  Widget _card(Tokens t, {required Widget child}) {
    return Container(
      decoration: BoxDecoration(
        color: t.surf,
        borderRadius: BorderRadius.circular(Dim.rCard),
        border: Border.all(color: t.line, width: 1.5),
      ),
      child: ClipRRect(borderRadius: BorderRadius.circular(Dim.rCard - 1.5), child: child),
    );
  }
}
