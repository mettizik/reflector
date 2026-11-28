import 'dart:convert';

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../data/emotions.dart';
import '../data/tags.dart';
import '../models/entry.dart';
import '../models/record.dart';

/// Локальне сховище (SQLite). Дані не залишають пристрій.
///
/// Версія 3: записи щоденника лежать у таблиці records (JSON у колонці data),
/// користувацькі категорії в categories. Таблиці версії 2 лишаються лише для переносу:
///   entries(id, ts, v, e, note)            — v, e: значення запису (середнє за емоціями)
///   entry_emotions(entry_id, ord, emotion_id, v, e)
///   tags(id, kind, label, custom)          — kind: act | who | where
///   entry_tags(entry_id, tag_id)
class Db {
  static Database? _db;

  static Future<Database> _open() async {
    final existing = _db;
    if (existing != null) return existing;
    final path = p.join(await getDatabasesPath(), 'emotions.db');
    final db = await openDatabase(
      path,
      version: 3,
      onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
      onCreate: (db, version) async {
        await _createV2(db);
        await _createV3(db);
      },
      onUpgrade: (db, oldV, newV) async {
        if (oldV < 2) await _migrateV1(db);
        if (oldV < 3) await _migrateV2(db);
      },
    );
    await _seedPresets(db);
    _db = db;
    return db;
  }

  static Future<void> _createV2(Database db) async {
    await db.execute(
      'CREATE TABLE entries('
      'id INTEGER PRIMARY KEY AUTOINCREMENT, '
      'ts INTEGER NOT NULL, '
      'v REAL NOT NULL, '
      'e REAL NOT NULL, '
      'note TEXT NOT NULL)',
    );
    await db.execute('CREATE INDEX idx_entries_ts ON entries(ts)');
    await db.execute(
      'CREATE TABLE entry_emotions('
      'entry_id INTEGER NOT NULL REFERENCES entries(id) ON DELETE CASCADE, '
      'ord INTEGER NOT NULL, '
      'emotion_id INTEGER NOT NULL, '
      'v REAL NOT NULL, '
      'e REAL NOT NULL, '
      'PRIMARY KEY(entry_id, ord))',
    );
    await db.execute('CREATE INDEX idx_ee_emotion ON entry_emotions(emotion_id)');
    await db.execute(
      'CREATE TABLE tags('
      'id INTEGER PRIMARY KEY, '
      'kind TEXT NOT NULL, '
      'label TEXT NOT NULL, '
      'custom INTEGER NOT NULL DEFAULT 0)',
    );
    await db.execute(
      'CREATE TABLE entry_tags('
      'entry_id INTEGER NOT NULL REFERENCES entries(id) ON DELETE CASCADE, '
      'tag_id INTEGER NOT NULL, '
      'PRIMARY KEY(entry_id, tag_id))',
    );
    await db.execute('CREATE INDEX idx_et_tag ON entry_tags(tag_id)');
  }

  /// Вставляє типові теги й оновлює їхні підписи (id лишаються незмінними).
  static Future<void> _seedPresets(Database db) async {
    for (final t in kPresetTags) {
      await db.insert(
        'tags',
        {'id': t.id, 'kind': t.kind, 'label': t.label, 'custom': 0},
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
      await db.update(
        'tags',
        {'label': t.label},
        where: 'id = ? AND custom = 0',
        whereArgs: [t.id],
      );
    }
  }

  /// Перенесення зі старої схеми (слова й контекст як текст у JSON).
  static Future<void> _migrateV1(Database db) async {
    await db.execute('ALTER TABLE entries RENAME TO entries_v1');
    await _createV2(db);
    await _seedPresets(db);
    final old = await db.query('entries_v1', orderBy: 'ts ASC');
    for (final r in old) {
      try {
        final words = (jsonDecode(r['words'] as String) as List<dynamic>).cast<String>();
        final picks = <EmotionPick>[];
        for (final w in words) {
          final em = emotionByName(w);
          if (em != null) picks.add(EmotionPick(emotionId: em.id, v: em.v, e: em.e));
        }
        if (picks.isEmpty) continue;
        final tagIds = <int>[];
        final ctx = jsonDecode(r['ctx'] as String) as Map<String, dynamic>;
        for (final kind in kTagKinds) {
          for (final label in ((ctx[kind] ?? <dynamic>[]) as List<dynamic>).cast<String>()) {
            tagIds.add(await _tagIdForLabel(db, kind, label));
          }
        }
        await _insertEntry(
          db,
          Entry(
            ts: DateTime.fromMillisecondsSinceEpoch(r['ts'] as int),
            picks: picks,
            tagIds: tagIds,
            note: (r['note'] as String?) ?? '',
          ),
        );
      } catch (_) {
        // Пошкоджений старий запис пропускаємо, решту переносимо.
      }
    }
    await db.execute('DROP TABLE entries_v1');
  }

  static Future<int> _tagIdForLabel(DatabaseExecutor db, String kind, String label) async {
    // Порівнюємо в Dart: SQLite не вміє ігнорувати регістр для кирилиці.
    final wanted = label.trim().toLowerCase();
    final same = await db.query(
      'tags',
      columns: ['id', 'label'],
      where: 'kind = ?',
      whereArgs: [kind],
    );
    for (final r in same) {
      if ((r['label'] as String).toLowerCase() == wanted) return r['id'] as int;
    }
    return _insertCustomTag(db, kind, label.trim());
  }

  static Future<int> _insertCustomTag(DatabaseExecutor db, String kind, String label) async {
    final m = await db.rawQuery('SELECT MAX(id) AS m FROM tags');
    final current = (m.first['m'] as int?) ?? 0;
    final id = current < kFirstCustomTagId ? kFirstCustomTagId : current + 1;
    await db.insert('tags', {'id': id, 'kind': kind, 'label': label, 'custom': 1});
    return id;
  }

  static Future<int> _insertEntry(DatabaseExecutor db, Entry en) async {
    final id = await db.insert('entries', {
      'ts': en.ts.millisecondsSinceEpoch,
      'v': en.v,
      'e': en.e,
      'note': en.note,
    });
    for (var i = 0; i < en.picks.length; i++) {
      final pk = en.picks[i];
      await db.insert('entry_emotions', {
        'entry_id': id,
        'ord': i,
        'emotion_id': pk.emotionId,
        'v': pk.v,
        'e': pk.e,
      });
    }
    for (final tagId in en.tagIds.toSet()) {
      await db.insert('entry_tags', {'entry_id': id, 'tag_id': tagId});
    }
    return id;
  }

  static Future<void> _createV3(Database db) async {
    await db.execute(
      'CREATE TABLE records('
      'id INTEGER PRIMARY KEY AUTOINCREMENT, '
      'ts INTEGER NOT NULL, '
      'data TEXT NOT NULL)',
    );
    await db.execute('CREATE INDEX idx_records_ts ON records(ts)');
    await db.execute('CREATE TABLE categories(name TEXT PRIMARY KEY)');
  }

  /// Перенос записів версії 2: емоція без ситуації, або ситуація, якщо була нотатка.
  static Future<void> _migrateV2(Database db) async {
    await _createV3(db);
    final rows = await db.query('entries', orderBy: 'ts ASC');
    final labels = <int, ({String kind, String label})>{
      for (final t in await db.query('tags'))
        t['id'] as int: (kind: t['kind'] as String, label: t['label'] as String),
    };
    for (final r in rows) {
      final id = r['id'] as int;
      final picks = await db.query(
        'entry_emotions',
        where: 'entry_id = ?',
        whereArgs: [id],
        orderBy: 'ord ASC',
      );
      final tagRows = await db.query('entry_tags', where: 'entry_id = ?', whereArgs: [id]);
      final attrs = {for (final k in Record.kAttrKeys) k: <String>[]};
      for (final t in tagRows) {
        final tag = labels[t['tag_id'] as int];
        if (tag != null && attrs.containsKey(tag.kind)) attrs[tag.kind]!.add(tag.label);
      }
      final note = ((r['note'] as String?) ?? '').trim();
      final record = Record(
        ts: DateTime.fromMillisecondsSinceEpoch(r['ts'] as int),
        kind: note.isEmpty ? RecordKind.emotion : RecordKind.situation,
        title: note,
        emotions: [
          for (final p in picks)
            EmotionRef(
              emotionId: p['emotion_id'] as int,
              v: (p['v'] as num).toDouble(),
              e: (p['e'] as num).toDouble(),
            ),
        ],
        attrs: attrs,
      );
      await db.insert('records', {
        'ts': record.ts.millisecondsSinceEpoch,
        'data': jsonEncode(record.toJson()),
      });
    }
  }

  // ---------- публічний API ----------

  /// Усі записи, найновіші першими.
  static Future<List<Record>> records() async {
    final db = await _open();
    final rows = await db.query('records', orderBy: 'ts DESC');
    return [
      for (final r in rows)
        Record.fromJson(r['id'] as int, jsonDecode(r['data'] as String) as Map<String, dynamic>),
    ];
  }

  /// Створює або оновлює запис; повертає його id.
  static Future<int> save(Record rec) async {
    final db = await _open();
    final values = {'ts': rec.ts.millisecondsSinceEpoch, 'data': jsonEncode(rec.toJson())};
    if (rec.id == null) {
      rec.id = await db.insert('records', values);
    } else {
      await db.update('records', values, where: 'id = ?', whereArgs: [rec.id]);
    }
    return rec.id!;
  }

  static Future<void> delete(int id) async {
    final db = await _open();
    await db.delete('records', where: 'id = ?', whereArgs: [id]);
  }

  static Future<List<String>> categories() async {
    final db = await _open();
    final rows = await db.query('categories', orderBy: 'name COLLATE NOCASE ASC');
    return [for (final r in rows) r['name'] as String];
  }

  /// Додає категорію й повертає її збережену форму (без урахування регістру).
  static Future<String> addCategory(String name) async {
    final db = await _open();
    final wanted = name.trim();
    for (final known in await categories()) {
      if (known.toLowerCase() == wanted.toLowerCase()) return known;
    }
    await db.insert('categories', {'name': wanted});
    return wanted;
  }

  static Future<void> deleteAll() async {
    final db = await _open();
    await db.transaction((txn) async {
      await txn.delete('records');
      await txn.delete('categories');
    });
  }
}
