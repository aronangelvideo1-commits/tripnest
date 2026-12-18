import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/stop.dart';
import '../../data/models/trip.dart';
import '../../providers/providers.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/empty_state.dart';
import 'stop_form_screen.dart';

class ItineraryTab extends ConsumerWidget {
  const ItineraryTab({super.key, required this.trip});

  final Trip trip;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stops = ref.watch(stopsProvider(trip.id));
    return stops.when(
      skipLoadingOnReload: true,
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => EmptyState(icon: Icons.error_outline, title: 'Could not load itinerary', message: '$e'),
      data: (list) {
        if (list.isEmpty) {
          return const EmptyState(
            icon: Icons.route_rounded,
            title: 'No stops planned',
            message: 'Add places and activities for each day of your trip.',
          );
        }
        // group by day
        final byDay = <int, List<Stop>>{};
        for (final s in list) {
          byDay.putIfAbsent(s.day, () => []).add(s);
        }
        final days = byDay.keys.toList()..sort();
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
          children: [
            for (final d in days) ...[
              Padding(
                padding: const EdgeInsets.only(top: 8, bottom: 8),
                child: Text('Day $d', style: Theme.of(context).textTheme.titleMedium),
              ),
              for (final s in byDay[d]!)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Dismissible(
                    key: ValueKey(s.id),
                    direction: DismissDirection.endToStart,
                    background: const DismissBackground(),
                    confirmDismiss: (_) => confirmDelete(context, title: 'Delete "${s.title}"?'),
                    onDismissed: (_) => ref.read(stopsProvider(trip.id).notifier).remove(s.id),
                    child: Card(
                      child: ListTile(
                        leading: CircleAvatar(
                          child: Text(s.time.isEmpty ? '--' : s.time, style: const TextStyle(fontSize: 11)),
                        ),
                        title: Text(s.title),
                        subtitle: Text(
                          [if (s.location.isNotEmpty) s.location, if (s.notes.isNotEmpty) s.notes].join('\n'),
                        ),
                        isThreeLine: s.location.isNotEmpty && s.notes.isNotEmpty,
                        trailing: const Icon(Icons.edit_outlined, size: 18),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => StopFormScreen(trip: trip, stop: s)),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ],
        );
      },
    );
  }
}
