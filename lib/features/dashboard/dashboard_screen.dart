import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/formatters.dart';
import '../../core/theme.dart';
import '../../data/models/dashboard_stats.dart';
import '../../providers/providers.dart';
import '../../widgets/budget_ring.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/trip_card.dart';
import '../trips/trip_detail_screen.dart';

/// Summary screen: overall budget ring, key numbers, next trip,
/// spending by category and the latest expenses.
class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key, required this.onOpenTrips});

  final VoidCallback onOpenTrips;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stats = ref.watch(dashboardProvider);
    final email = ref.watch(authControllerProvider)?.email ?? '';
    final name = email.contains('@') ? email.split('@').first : 'traveller';

    return stats.when(
      skipLoadingOnReload: true,
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => EmptyState(icon: Icons.error_outline, title: 'Could not load dashboard', message: '$e'),
      data: (s) {
        if (s.totalTrips == 0) {
          return EmptyState(
            icon: Icons.luggage_rounded,
            title: 'Ayubowan, $name!',
            message: 'Plan your first Sri Lankan adventure. Everything works offline.',
            actionLabel: 'Plan a trip',
            onAction: onOpenTrips,
          );
        }
        return RefreshIndicator(
          onRefresh: () => ref.read(syncControllerProvider.notifier).syncNow(),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text('Ayubowan, $name', style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 16),
              _OverviewCard(stats: s),
              const SizedBox(height: 20),
              _SectionTitle('Next trip', action: 'All trips', onAction: onOpenTrips),
              if (s.nextTrip == null)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: Text('No upcoming trips. Time to plan one!'),
                )
              else
                TripCard(
                  trip: s.nextTrip!,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => TripDetailScreen(tripId: s.nextTrip!.id)),
                  ),
                ),
              const SizedBox(height: 20),
              const _SectionTitle('Spending by category'),
              _CategoryBars(stats: s),
              const SizedBox(height: 20),
              const _SectionTitle('Recent expenses'),
              if (s.recentExpenses.isEmpty)
                const Padding(padding: EdgeInsets.symmetric(vertical: 8), child: Text('No expenses recorded yet.'))
              else
                ...s.recentExpenses.map(
                  (e) => ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: CircleAvatar(child: Icon(AppTheme.categoryIcon(e.category))),
                    title: Text(e.title),
                    subtitle: Text('${e.category} | ${Fmt.date(e.date)}'),
                    trailing: Text(Fmt.money(e.amount), style: Theme.of(context).textTheme.labelLarge),
                  ),
                ),
              const SizedBox(height: 80),
            ],
          ),
        );
      },
    );
  }
}

class _OverviewCard extends StatelessWidget {
  const _OverviewCard({required this.stats});
  final DashboardStats stats;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            BudgetRing(spent: stats.totalSpent, budget: stats.totalBudget, size: 130),
            const SizedBox(width: 20),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _Stat(label: 'Trips', value: '${stats.totalTrips}', sub: '${stats.upcomingTrips} upcoming'),
                  const SizedBox(height: 12),
                  Text('Total budget', style: text.labelMedium),
                  Text(Fmt.money(stats.totalBudget), style: text.titleMedium),
                  const SizedBox(height: 8),
                  Text('Total spent', style: text.labelMedium),
                  Text(Fmt.money(stats.totalSpent), style: text.titleMedium),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value, required this.sub});
  final String label;
  final String value;
  final String sub;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: text.labelMedium),
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(value, style: text.headlineMedium?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(width: 8),
            Text(sub, style: text.bodySmall),
          ],
        ),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title, {this.action, this.onAction});
  final String title;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          if (action != null) TextButton(onPressed: onAction, child: Text(action!)),
        ],
      ),
    );
  }
}

class _CategoryBars extends StatelessWidget {
  const _CategoryBars({required this.stats});
  final DashboardStats stats;

  @override
  Widget build(BuildContext context) {
    if (stats.spentByCategory.isEmpty) {
      return const Padding(padding: EdgeInsets.symmetric(vertical: 8), child: Text('Add expenses to see a breakdown.'));
    }
    final entries = stats.spentByCategory.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final total = stats.totalSpent <= 0 ? 1 : stats.totalSpent;
    return Column(
      children: entries.map((e) {
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            children: [
              Icon(AppTheme.categoryIcon(e.key), size: 20),
              const SizedBox(width: 12),
              SizedBox(width: 78, child: Text(e.key)),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(value: e.value / total, minHeight: 10),
                ),
              ),
              const SizedBox(width: 12),
              Text('${(e.value / total * 100).round()}%'),
            ],
          ),
        );
      }).toList(),
    );
  }
}
