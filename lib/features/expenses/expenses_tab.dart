import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/formatters.dart';
import '../../core/theme.dart';
import '../../data/models/trip.dart';
import '../../providers/providers.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/empty_state.dart';
import 'expense_form_screen.dart';

class ExpensesTab extends ConsumerWidget {
  const ExpensesTab({super.key, required this.trip});

  final Trip trip;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final expenses = ref.watch(expensesProvider(trip.id));
    return expenses.when(
      skipLoadingOnReload: true,
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => EmptyState(icon: Icons.error_outline, title: 'Could not load expenses', message: '$e'),
      data: (list) {
        if (list.isEmpty) {
          return const EmptyState(
            icon: Icons.receipt_long_rounded,
            title: 'No expenses yet',
            message: 'Record what you spend to stay within budget.',
          );
        }
        final total = list.fold<double>(0, (s, e) => s + e.amount);
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text('Total spent: ${Fmt.money(total)}', style: Theme.of(context).textTheme.titleMedium),
            ),
            for (final e in list)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Dismissible(
                  key: ValueKey(e.id),
                  direction: DismissDirection.endToStart,
                  background: const DismissBackground(),
                  confirmDismiss: (_) => confirmDelete(context, title: 'Delete "${e.title}"?'),
                  onDismissed: (_) => ref.read(expensesProvider(trip.id).notifier).remove(e.id),
                  child: Card(
                    child: ListTile(
                      leading: CircleAvatar(child: Icon(AppTheme.categoryIcon(e.category))),
                      title: Text(e.title),
                      subtitle: Text('${e.category} | ${Fmt.date(e.date)}'),
                      trailing: Text(Fmt.money(e.amount), style: Theme.of(context).textTheme.labelLarge),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => ExpenseFormScreen(trip: trip, expense: e)),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
