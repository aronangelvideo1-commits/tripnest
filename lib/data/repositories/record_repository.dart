import '../local/local_store.dart';
import '../models/entity.dart';

/// Generic offline-first repository.
/// All reads and writes go to SQLite only; the [SyncService] mirrors the
/// changes to the server in the background. That is why every screen keeps
/// working with no connection.
class RecordRepository<T extends Entity> {
  RecordRepository({
    required this.local,
    required this.collection,
    required this.fromMap,
  });

  final LocalStore local;
  final String collection;
  final T Function(Map<String, dynamic>) fromMap;

  /// READ
  Future<List<T>> getAll({String? parentId}) async {
    final rows = await local.list(collection, parentId: parentId);
    return rows.map((r) => fromMap(r.data)).toList();
  }

  Future<T?> getById(String id) async {
    final row = await local.find(collection, id);
    if (row == null || row.deleted) return null;
    return fromMap(row.data);
  }

  /// CREATE and UPDATE (same operation: upsert + mark dirty).
  Future<void> save(T entity) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final data = entity.toMap()..['updatedAt'] = now;
    await local.upsert(
      collection: collection,
      id: entity.id,
      data: data,
      updatedAt: now,
      parentId: entity.parentId,
    );
  }

  /// DELETE (soft delete -> tombstone until the server confirms).
  Future<void> delete(String id) async {
    await local.markDeleted(collection, id, DateTime.now().millisecondsSinceEpoch);
  }

  /// Deletes every child of a parent (used for cascading trip deletes).
  Future<void> deleteByParent(String parentId) async {
    final rows = await local.list(collection, parentId: parentId);
    for (final r in rows) {
      await delete(r.id);
    }
  }
}
