import 'package:flutter/material.dart';

import '../services/catalog.dart';
import '../services/diary_store.dart';
import '../services/settings.dart';
import '../theme.dart';
import '../widgets/buttons.dart';
import '../widgets/chips.dart';
import '../widgets/inputs.dart';

/// Edits one catalog list: add, rename and remove items, or restore the defaults.
class CatalogScreen extends StatefulWidget {
  const CatalogScreen({
    super.key,
    required this.settings,
    required this.store,
    required this.listKey,
    required this.title,
  });

  final AppSettings settings;
  final DiaryStore store;
  final String listKey;
  final String title;

  @override
  State<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends State<CatalogScreen> {
  Catalog get _catalog => widget.settings.catalog;

  List<String> get _items => _catalog.items(widget.listKey);

  void _snack(String msg) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));

  Future<void> _add() async {
    final name = await askLine(context, title: 'Новий пункт', hint: widget.title);
    if (name == null) return;
    if (_catalog.add(widget.listKey, name) == null) {
      _snack('Такий пункт уже є.');
      return;
    }
    await widget.settings.persist();
    setState(() {});
  }

  Future<void> _rename(String from) async {
    final to = await askLine(
      context,
      title: 'Нова назва',
      hint: widget.title,
      initial: from,
      action: 'Зберегти',
    );
    if (to == null || to == from) return;
    if (!_catalog.rename(widget.listKey, from, to)) {
      _snack('Така назва вже є.');
      return;
    }
    await widget.store.relabel(widget.listKey, from, to);
    await widget.settings.persist();
    setState(() {});
  }

  Future<void> _remove(String name) async {
    if (!await confirm(context, 'Прибрати «$name» зі списку? У записах воно лишиться.', yes: 'Прибрати')) {
      return;
    }
    _catalog.remove(widget.listKey, name);
    await widget.settings.persist();
    setState(() {});
  }

  Future<void> _reset() async {
    if (!await confirm(context, 'Повернути типовий список?', yes: 'Повернути')) return;
    _catalog.reset(widget.listKey);
    await widget.settings.persist();
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    final items = _items;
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
            Text(widget.title, style: serif(30, height: 1.2)),
            const SizedBox(height: 8),
            Text(
              'Зміни стосуються нових записів. Перейменування оновлює й старі записи, прибрання їх не чіпає.',
              style: sans(13, color: t.muted, height: 1.45),
            ),
            const SizedBox(height: 18),
            for (final name in items)
              Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.fromLTRB(18, 2, 6, 2),
                decoration: BoxDecoration(
                  color: t.fill,
                  borderRadius: BorderRadius.circular(Dim.rInner),
                  border: Border.all(color: t.edge),
                ),
                child: Row(
                  children: [
                    Expanded(child: Text(name, style: sans(16, w: 600, color: t.ink))),
                    IconButton(
                      tooltip: 'Перейменувати',
                      onPressed: () => _rename(name),
                      icon: Icon(Icons.edit_outlined, color: t.muted),
                    ),
                    IconButton(
                      tooltip: 'Прибрати',
                      onPressed: () => _remove(name),
                      icon: Icon(Icons.delete_outline_rounded, color: t.muted),
                    ),
                  ],
                ),
              ),
            if (items.isEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text('Список порожній.', style: sans(15, color: t.muted)),
              ),
            const SizedBox(height: 4),
            Align(
              alignment: Alignment.centerLeft,
              child: AddPill(label: '＋ Додати', onTap: _add),
            ),
            const SizedBox(height: 18),
            Center(child: QuietLink(label: 'Повернути типовий список', onTap: _reset)),
          ],
        ),
      ),
    );
  }
}
