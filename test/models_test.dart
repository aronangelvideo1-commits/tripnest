import 'package:flutter_test/flutter_test.dart';
import 'package:tripnest/data/models/dashboard_stats.dart';
import 'package:tripnest/data/models/expense.dart';
import 'package:tripnest/data/models/packing_item.dart';
import 'package:tripnest/data/models/stop.dart';
import 'package:tripnest/data/models/trip.dart';

Trip _trip(String id, DateTime s, DateTime e, double budget) => Trip(
      id: id,
      name: 'T$id',
      destination: 'Ella',
      startDate: s,
      endDate: e,
      budget: budget,
    );

void main() {
  test('Trip map round trip keeps every field', () {
    final t = Trip(
      id: '1',
      name: 'Hill country',
      destination: 'Ella',
      startDate: DateTime(2027, 3, 1),
      endDate: DateTime(2027, 3, 4),
      budget: 50000,
      notes: 'Bring jacket',
    );
    final back = Trip.fromMap(t.toMap());
    expect(back.name, t.name);
    expect(back.startDate, t.startDate);
    expect(back.budget, 50000);
    expect(back.days, 4);
  });

  test('Stop / Expense / PackingItem round trips', () {
    const s = Stop(id: 's', tripId: 't', title: 'Nine Arches', location: 'Ella', day: 2, time: '09:30');
    expect(Stop.fromMap(s.toMap()).time, '09:30');
    expect(s.parentId, 't');

    final e = Expense(id: 'e', tripId: 't', title: 'Tuk tuk', category: 'Transport', amount: 1200.5, date: DateTime(2027, 3, 2));
    expect(Expense.fromMap(e.toMap()).amount, 1200.5);

    const p = PackingItem(id: 'p', tripId: 't', name: 'Sunscreen');
    expect(PackingItem.fromMap(p.copyWith(packed: true).toMap()).packed, isTrue);
  });

  test('Trip.isUpcoming compares with end date', () {
    final now = DateTime(2027, 5, 10);
    expect(_trip('a', DateTime(2027, 5, 1), DateTime(2027, 5, 10), 1).isUpcoming(now), isTrue);
    expect(_trip('b', DateTime(2027, 4, 1), DateTime(2027, 4, 5), 1).isUpcoming(now), isFalse);
  });

  test('DashboardStats aggregates budget, spending and next trip', () {
    final now = DateTime(2027, 5, 10);
    final trips = [
      _trip('past', DateTime(2027, 1, 1), DateTime(2027, 1, 3), 10000),
      _trip('soon', DateTime(2027, 6, 1), DateTime(2027, 6, 5), 20000),
      _trip('later', DateTime(2027, 8, 1), DateTime(2027, 8, 5), 30000),
    ];
    final expenses = [
      Expense(id: '1', tripId: 'soon', title: 'Bus', category: 'Transport', amount: 1000, date: DateTime(2027, 6, 1)),
      Expense(id: '2', tripId: 'soon', title: 'Rice', category: 'Food', amount: 500, date: DateTime(2027, 6, 2)),
      Expense(id: '3', tripId: 'past', title: 'Train', category: 'Transport', amount: 500, date: DateTime(2027, 1, 2)),
    ];
    final s = DashboardStats.compute(trips, expenses, now: now);
    expect(s.totalTrips, 3);
    expect(s.upcomingTrips, 2);
    expect(s.totalBudget, 60000);
    expect(s.totalSpent, 2000);
    expect(s.nextTrip!.id, 'soon');
    expect(s.spentByCategory['Transport'], 1500);
    expect(s.recentExpenses.first.id, '2');
    expect(s.ratio, closeTo(2000 / 60000, 1e-9));
  });

  test('DashboardStats handles empty data', () {
    final s = DashboardStats.compute([], []);
    expect(s.ratio, 0);
    expect(s.nextTrip, isNull);
  });
}
