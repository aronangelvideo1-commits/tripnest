import 'entity.dart';

/// One itinerary item (place / activity) inside a trip.
class Stop implements Entity {
  @override
  final String id;
  final String tripId;
  final String title;
  final String location;
  final int day; // 1-based day number inside the trip
  final String time; // free text such as "08:30"
  final String notes;

  const Stop({
    required this.id,
    required this.tripId,
    required this.title,
    required this.location,
    required this.day,
    this.time = '',
    this.notes = '',
  });

  @override
  String? get parentId => tripId;

  Stop copyWith({String? title, String? location, int? day, String? time, String? notes}) {
    return Stop(
      id: id,
      tripId: tripId,
      title: title ?? this.title,
      location: location ?? this.location,
      day: day ?? this.day,
      time: time ?? this.time,
      notes: notes ?? this.notes,
    );
  }

  @override
  Map<String, dynamic> toMap() => {
        'id': id,
        'tripId': tripId,
        'title': title,
        'location': location,
        'day': day,
        'time': time,
        'notes': notes,
      };

  factory Stop.fromMap(Map<String, dynamic> m) => Stop(
        id: m['id'] as String,
        tripId: m['tripId'] as String,
        title: (m['title'] ?? '') as String,
        location: (m['location'] ?? '') as String,
        day: (m['day'] as num?)?.toInt() ?? 1,
        time: (m['time'] ?? '') as String,
        notes: (m['notes'] ?? '') as String,
      );
}
