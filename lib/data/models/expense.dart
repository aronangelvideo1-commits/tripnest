import 'entity.dart';

class Expense implements Entity {
  @override
  final String id;
  final String tripId;
  final String title;
  final String category;
  final double amount;
  final DateTime date;

  const Expense({
    required this.id,
    required this.tripId,
    required this.title,
    required this.category,
    required this.amount,
    required this.date,
  });

  @override
  String? get parentId => tripId;

  Expense copyWith({String? title, String? category, double? amount, DateTime? date}) {
    return Expense(
      id: id,
      tripId: tripId,
      title: title ?? this.title,
      category: category ?? this.category,
      amount: amount ?? this.amount,
      date: date ?? this.date,
    );
  }

  @override
  Map<String, dynamic> toMap() => {
        'id': id,
        'tripId': tripId,
        'title': title,
        'category': category,
        'amount': amount,
        'date': date.toIso8601String(),
      };

  factory Expense.fromMap(Map<String, dynamic> m) => Expense(
        id: m['id'] as String,
        tripId: m['tripId'] as String,
        title: (m['title'] ?? '') as String,
        category: (m['category'] ?? 'Other') as String,
        amount: (m['amount'] as num?)?.toDouble() ?? 0,
        date: DateTime.parse(m['date'] as String),
      );
}
