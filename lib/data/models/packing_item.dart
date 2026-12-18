import 'entity.dart';

class PackingItem implements Entity {
  @override
  final String id;
  final String tripId;
  final String name;
  final bool packed;

  const PackingItem({
    required this.id,
    required this.tripId,
    required this.name,
    this.packed = false,
  });

  @override
  String? get parentId => tripId;

  PackingItem copyWith({String? name, bool? packed}) => PackingItem(
        id: id,
        tripId: tripId,
        name: name ?? this.name,
        packed: packed ?? this.packed,
      );

  @override
  Map<String, dynamic> toMap() => {'id': id, 'tripId': tripId, 'name': name, 'packed': packed};

  factory PackingItem.fromMap(Map<String, dynamic> m) => PackingItem(
        id: m['id'] as String,
        tripId: m['tripId'] as String,
        name: (m['name'] ?? '') as String,
        packed: (m['packed'] ?? false) as bool,
      );
}
