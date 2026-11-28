import 'package:flutter/foundation.dart';

import '../models/record.dart';
import 'db.dart';

/// In-memory view of the diary backed by the database.
class DiaryStore extends ChangeNotifier {
  List<Record> _records = [];
  List<String> _categories = [];

  /// All records, newest first.
  List<Record> get records => _records;

  /// User-defined category names.
  List<String> get categories => _categories;

  Future<void> load() async {
    _records = await Db.records();
    _categories = await Db.categories();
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

  /// Adds a category and returns its stored spelling.
  Future<String> addCategory(String name) async {
    final stored = await Db.addCategory(name);
    await load();
    return stored;
  }

  Future<void> deleteAll() async {
    await Db.deleteAll();
    await load();
  }
}
