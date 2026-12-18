/// Contract every synchronised record fulfils. The generic
/// [RecordRepository] and [SyncService] only know about this interface,
/// so adding a new feature (e.g. "Notes") needs no change in the sync layer.
abstract class Entity {
  String get id;

  /// Id of the owning trip (null for a Trip itself).
  String? get parentId;

  Map<String, dynamic> toMap();
}
