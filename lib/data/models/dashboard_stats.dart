import 'expense.dart';
import 'trip.dart';

/// Pure aggregation used by the dashboard (unit tested).
class DashboardStats {
  final int totalTrips;
  final int upcomingTrips;
  final double totalBudget;
  final double totalSpent;
  final Trip? nextTrip;
  final List<Expense> recentExpenses;
  final Map<String, double> spentByCategory;

  const DashboardStats({
    required this.totalTrips,
    required this.upcomingTrips,
    required this.totalBudget,
    required this.totalSpent,
    required this.nextTrip,
    required this.recentExpenses,
    required this.spentByCategory,
  });

  double get ratio => totalBudget <= 0 ? 0 : totalSpent / totalBudget;

  factory DashboardStats.compute(List<Trip> trips, List<Expense> expenses, {DateTime? now}) {
    final upcoming = trips.where((t) => t.isUpcoming(now)).toList()
      ..sort((a, b) => a.startDate.compareTo(b.startDate));
    final byCategory = <String, double>{};
    var spent = 0.0;
    for (final e in expenses) {
      spent += e.amount;
      byCategory[e.category] = (byCategory[e.category] ?? 0) + e.amount;
    }
    final recent = [...expenses]..sort((a, b) => b.date.compareTo(a.date));
    return DashboardStats(
      totalTrips: trips.length,
      upcomingTrips: upcoming.length,
      totalBudget: trips.fold(0.0, (s, t) => s + t.budget),
      totalSpent: spent,
      nextTrip: upcoming.isEmpty ? null : upcoming.first,
      recentExpenses: recent.take(3).toList(),
      spentByCategory: byCategory,
    );
  }
}
