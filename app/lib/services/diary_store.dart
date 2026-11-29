import 'package:flutter/foundation.dart';

import '../models/record.dart';
import 'db.dart';

/// In-memory view of the diary backed by the database.
class DiaryStore extends ChangeNotifier {
  List<Record> _records = [];
  List<String> _legacyCategories = [];

  /// All records, newest first.
  List<Record> get records => _records;

  /// Categories kept by older versions in the database; only used to seed the catalog.
  List<String> get legacyCategories => _legacyCategories;

  Future<void> load() async {
    _records = await Db.records();
    _legacyCategories = await Db.categories();
    notifyListeners();
  }

  /// Creates or updates [record].
  Future<void> save(Record record) async {
    await Db.save(record);
    await load();
  }

  Future<void> delete(Record record) async {
    final id = record.id;
    if (id == null) return;
    await Db.delete(id);
    await load();
  }

  /// Renames a category or an attribute value in every record that uses it.
  Future<void> relabel(String group, String from, String to) async {
    for (final r in _records) {
      if (r.relabel(group, from, to)) await Db.save(r);
    }
    await load();
  }

  Future<void> deleteAll() async {
    await Db.deleteAll();
    await load();
  }
}
