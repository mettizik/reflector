import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../data/modules.dart';

/// Longest allowed label of a catalog item.
const int kMaxLabelLength = 30;

const String _prefsKey = 'catalog';

/// Case-insensitive position of [name] in [list], or -1.
int indexOfLabel(List<String> list, String name) {
  final wanted = name.trim().toLowerCase();
  return list.indexWhere((x) => x.toLowerCase() == wanted);
}

/// Adds [name] unless it is empty or already there. Returns the stored spelling or null.
String? addLabel(List<String> list, String name) {
  final clean = name.trim();
  if (clean.isEmpty || indexOfLabel(list, clean) >= 0) return null;
  list.add(clean);
  return clean;
}

/// Renames [from] to [to] unless [to] is empty or taken by another item. Returns true on success.
bool renameLabel(List<String> list, String from, String to) {
  final clean = to.trim();
  final i = list.indexOf(from);
  if (clean.isEmpty || i < 0) return false;
  final taken = indexOfLabel(list, clean);
  if (taken >= 0 && taken != i) return false;
  list[i] = clean;
  return true;
}

/// User-editable lists: categories and the options of every attribute group.
class Catalog {
  Catalog(Map<String, List<String>> lists)
      : _lists = {for (final e in lists.entries) e.key: [...e.value]};

  final Map<String, List<String>> _lists;

  /// Factory contents of every list.
  static Map<String, List<String>> defaults() => {
        kCategoriesKey: [...kDefaultCategories],
        for (final g in kAttrGroups) g.key: [...g.options],
      };

  /// Items of the list [key] (categories or an attribute group key).
  List<String> items(String key) => List.unmodifiable(_lists[key] ?? const <String>[]);

  /// Returns the stored spelling, or null when [name] is empty or already there.
  String? add(String key, String name) => addLabel(_lists.putIfAbsent(key, () => []), name);

  bool rename(String key, String from, String to) => renameLabel(_lists[key] ?? [], from, to);

  void remove(String key, String name) => _lists[key]?.remove(name);

  void reset(String key) => _lists[key] = defaults()[key] ?? [];

  /// Reads the stored lists; on the first run [legacyCategories] extend the default categories.
  static Catalog load(SharedPreferences prefs, {List<String> legacyCategories = const []}) {
    final lists = defaults();
    final raw = prefs.getString(_prefsKey);
    if (raw == null) {
      for (final c in legacyCategories) {
        addLabel(lists[kCategoriesKey]!, c);
      }
      return Catalog(lists);
    }
    final stored = jsonDecode(raw) as Map<String, dynamic>;
    for (final e in stored.entries) {
      lists[e.key] = (e.value as List<dynamic>).cast<String>();
    }
    return Catalog(lists);
  }

  Future<void> save(SharedPreferences prefs) => prefs.setString(_prefsKey, jsonEncode(_lists));
}
