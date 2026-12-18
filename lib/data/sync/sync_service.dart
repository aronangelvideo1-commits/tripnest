import '../local/local_store.dart';
import '../remote/rtdb_api.dart';

class SyncResult {
  final int pushed;
  final int pulled;
  final int removed;
  const SyncResult({this.pushed = 0, this.pulled = 0, this.removed = 0});
}

/// Two-phase synchronisation:
///   1. PUSH  every locally changed row (PUT) or tombstone (DELETE)
///   2. PULL  the remote collections and merge (last-write-wins by updatedAt)
///
/// Conflict rules (see [shouldApplyRemote]):
///   * row not on device            -> insert remote copy
///   * row changed locally (dirty)  -> local wins, it was pushed in phase 1 / will be next time
///   * row clean                    -> overwrite only if remote.updatedAt is newer
///   * clean local row missing remotely -> it was deleted on another device -> purge
class SyncService {
  SyncService(this._local, this._remote);

  final LocalStore _local;
  final RtdbApi _remote;

  static const List<String> collections = ['trips', 'stops', 'expenses', 'packing'];

  /// Pure decision function - unit tested.
  static bool shouldApplyRemote({
    required bool hasLocal,
    bool localDirty = false,
    int localUpdatedAt = 0,
    required int remoteUpdatedAt,
  }) {
    if (!hasLocal) return true;
    if (localDirty) return false;
    return remoteUpdatedAt > localUpdatedAt;
  }

  Future<SyncResult> sync() async {
    var pushed = 0, pulled = 0, removed = 0;

    // ---- Phase 1: push
    final dirty = await _local.dirtyRows();
    for (final row in dirty) {
      if (row.deleted) {
        await _remote.delete(row.collection, row.id);
        await _local.purge(row.collection, row.id);
      } else {
        await _remote.put(row.collection, row.id, {...row.data, 'updatedAt': row.updatedAt});
        await _local.markClean(row.collection, row.id, row.updatedAt);
      }
      pushed++;
    }

    // ---- Phase 2: pull + merge
    for (final c in collections) {
      final remote = await _remote.getCollection(c);
      final localRows = await _local.allRows(c);
      final byId = {for (final r in localRows) r.id: r};

      for (final entry in remote.entries) {
        if (entry.value is! Map) continue;
        final data = Map<String, dynamic>.from(entry.value as Map);
        final remoteUpdated = (data['updatedAt'] as num?)?.toInt() ?? 0;
        final local = byId[entry.key];
        final apply = shouldApplyRemote(
          hasLocal: local != null,
          localDirty: local?.dirty ?? false,
          localUpdatedAt: local?.updatedAt ?? 0,
          remoteUpdatedAt: remoteUpdated,
        );
        if (apply) {
          await _local.upsert(
            collection: c,
            id: entry.key,
            data: data,
            updatedAt: remoteUpdated,
            parentId: data['tripId'] as String?,
            dirty: false,
          );
          pulled++;
        }
      }

      for (final l in localRows) {
        if (!l.dirty && !remote.containsKey(l.id)) {
          await _local.purge(c, l.id); // deleted on another device
          removed++;
        }
      }
    }
    return SyncResult(pushed: pushed, pulled: pulled, removed: removed);
  }
}
