import 'dart:convert';

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// A row of the local `records` table.
class LocalRow {
  final String id;
  final String collection;
  final String? parentId;
  final Map<String, dynamic> data;
  final int updatedAt;
  final bool deleted; // tombstone: deleted locally, delete not yet pushed
  final bool dirty; // changed locally, not yet pushed to the server

  const LocalRow({
    required this.id,
    required this.collection,
    required this.parentId,
    required this.data,
    required this.updatedAt,
    required this.deleted,
    required this.dirty,
  });

  factory LocalRow.fromDb(Map<String, Object?> r) => LocalRow(
        id: r['id'] as String,
        collection: r['collection'] as String,
        parentId: r['parent_id'] as String?,
        data: Map<String, dynamic>.from(jsonDecode(r['data'] as String) as Map),
        updatedAt: r['updated_at'] as int,
        deleted: (r['deleted'] as int) == 1,
        dirty: (r['dirty'] as int) == 1,
      );
}

/// SQLite data source. One generic table keeps every collection
/// (trips, stops, expenses, packing) in the same shape, which lets the
/// sync engine treat them uniformly.
class LocalStore {
  Database? _db;

  Future<Database> get _database async => _db ??= await _open();

  Future<Database> _open() async {
    final path = p.join(await getDatabasesPath(), 'tripnest.db');
    return openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE records (
            id TEXT NOT NULL,
            collection TEXT NOT NULL,
            parent_id TEXT,
            data TEXT NOT NULL,
            updated_at INTEGER NOT NULL,
            deleted INTEGER NOT NULL DEFAULT 0,
            dirty INTEGER NOT NULL DEFAULT 1,
            PRIMARY KEY (collection, id)
          )
        ''');
        await db.execute('CREATE INDEX idx_records_parent ON records(collection, parent_id)');
        await db.execute('CREATE INDEX idx_records_dirty ON records(dirty)');
      },
    );
  }

  // ---------------------------------------------------------------- CREATE / UPDATE
  Future<void> upsert({
    required String collection,
    required String id,
    required Map<String, dynamic> data,
    required int updatedAt,
    String? parentId,
    bool dirty = true,
    bool deleted = false,
  }) async {
    final db = await _database;
    await db.insert(
      'records',
      {
        'id': id,
        'collection': collection,
        'parent_id': parentId,
        'data': jsonEncode(data),
        'updated_at': updatedAt,
        'deleted': deleted ? 1 : 0,
        'dirty': dirty ? 1 : 0,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // ---------------------------------------------------------------- READ
  /// Live (not deleted) rows of a collection, optionally for one parent.
  Future<List<LocalRow>> list(String collection, {String? parentId}) async {
    final db = await _database;
    final rows = await db.query(
      'records',
      where: parentId == null
          ? 'collection = ? AND deleted = 0'
          : 'collection = ? AND deleted = 0 AND parent_id = ?',
      whereArgs: parentId == null ? [collection] : [collection, parentId],
    );
    return rows.map(LocalRow.fromDb).toList();
  }

  /// Every row (including tombstones) - used by the sync engine.
  Future<List<LocalRow>> allRows(String collection) async {
    final db = await _database;
    final rows = await db.query('records', where: 'collection = ?', whereArgs: [collection]);
    return rows.map(LocalRow.fromDb).toList();
  }

  Future<LocalRow?> find(String collection, String id) async {
    final db = await _database;
    final rows = await db.query(
      'records',
      where: 'collection = ? AND id = ?',
      whereArgs: [collection, id],
      limit: 1,
    );
    return rows.isEmpty ? null : LocalRow.fromDb(rows.first);
  }

  Future<List<LocalRow>> dirtyRows() async {
    final db = await _database;
    final rows = await db.query('records', where: 'dirty = 1', orderBy: 'updated_at ASC');
    return rows.map(LocalRow.fromDb).toList();
  }

  Future<int> pendingCount() async {
    final db = await _database;
    final r = await db.rawQuery('SELECT COUNT(*) AS c FROM records WHERE dirty = 1');
    return (r.first['c'] as int?) ?? 0;
  }

  // ---------------------------------------------------------------- DELETE
  /// Soft delete: keep a tombstone so the deletion can be pushed later.
  Future<void> markDeleted(String collection, String id, int updatedAt) async {
    final db = await _database;
    await db.update(
      'records',
      {'deleted': 1, 'dirty': 1, 'updated_at': updatedAt},
      where: 'collection = ? AND id = ?',
      whereArgs: [collection, id],
    );
  }

  /// Hard delete (after the server confirmed, or when the server removed it).
  Future<void> purge(String collection, String id) async {
    final db = await _database;
    await db.delete('records', where: 'collection = ? AND id = ?', whereArgs: [collection, id]);
  }

  // ---------------------------------------------------------------- SYNC HELPERS
  /// Clears the dirty flag only if the row was not edited again while the
  /// push request was in flight (compares updated_at).
  Future<void> markClean(String collection, String id, int updatedAt) async {
    final db = await _database;
    await db.update(
      'records',
      {'dirty': 0},
      where: 'collection = ? AND id = ? AND updated_at = ?',
      whereArgs: [collection, id, updatedAt],
    );
  }

  Future<void> clearAll() async {
    final db = await _database;
    await db.delete('records');
  }
}
