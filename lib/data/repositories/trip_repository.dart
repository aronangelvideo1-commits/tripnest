import '../models/trip.dart';
import 'record_repository.dart';

/// Trip repository adds the cascade rule: deleting a trip removes its
/// stops, expenses and packing items too.
class TripRepository extends RecordRepository<Trip> {
  TripRepository({
    required super.local,
    required this.children,
  }) : super(collection: 'trips', fromMap: Trip.fromMap);

  final List<RecordRepository> children;

  Future<void> deleteTrip(String tripId) async {
    for (final c in children) {
      await c.deleteByParent(tripId);
    }
    await delete(tripId);
  }
}
