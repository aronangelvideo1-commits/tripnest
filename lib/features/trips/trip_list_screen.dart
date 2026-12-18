import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/trip.dart';
import '../../providers/providers.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/trip_card.dart';
import 'trip_detail_screen.dart';

enum TripFilter { all, upcoming, past }

/// List of trips with live search, filter chips and swipe-to-delete.
class TripListScreen extends ConsumerStatefulWidget {
  const TripListScreen({super.key});

  @override
  ConsumerState<TripListScreen> createState() => _TripListScreenState();
}

class _TripListScreenState extends ConsumerState<TripListScreen> {
  final _search = TextEditingController();
  String _query = '';
  TripFilter _filter = TripFilter.all;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<Trip> _apply(List<Trip> trips) {
    final q = _query.trim().toLowerCase();
    return trips.where((t) {
      final matchesQuery = q.isEmpty ||
          t.name.toLowerCase().contains(q) ||
          t.destination.toLowerCase().contains(q);
      final matchesFilter = switch (_filter) {
        TripFilter.all => true,
        TripFilter.upcoming => t.isUpcoming(),
        TripFilter.past => !t.isUpcoming(),
      };
      return matchesQuery && matchesFilter;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final trips = ref.watch(tripsProvider);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: TextField(
            controller: _search,
            onChanged: (v) => setState(() => _query = v),
            decoration: InputDecoration(
              hintText: 'Search by name or destination',
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: _query.isEmpty
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () {
                        _search.clear();
                        setState(() => _query = '');
                      },
                    ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              for (final f in TripFilter.values)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(f.name[0].toUpperCase() + f.name.substring(1)),
                    selected: _filter == f,
                    onSelected: (_) => setState(() => _filter = f),
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: trips.when(
            skipLoadingOnReload: true,
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => EmptyState(icon: Icons.error_outline, title: 'Could not load trips', message: '$e'),
            data: (all) {
              if (all.isEmpty) {
                return const EmptyState(
                  icon: Icons.map_outlined,
                  title: 'No trips yet',
                  message: 'Tap "New trip" to start planning.',
                );
              }
              final shown = _apply(all);
              if (shown.isEmpty) {
                return const EmptyState(
                  icon: Icons.search_off_rounded,
                  title: 'No matching trips',
                  message: 'Try a different search or filter.',
                );
              }
              return ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
                itemCount: shown.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (context, i) {
                  final trip = shown[i];
                  return Dismissible(
                    key: ValueKey(trip.id),
                    direction: DismissDirection.endToStart,
                    background: const DismissBackground(),
                    confirmDismiss: (_) => confirmDelete(
                      context,
                      title: 'Delete "${trip.name}"?',
                      message: 'Its itinerary, expenses and packing list will also be deleted.',
                    ),
                    onDismissed: (_) => ref.read(tripsProvider.notifier).remove(trip.id),
                    child: TripCard(
                      trip: trip,
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => TripDetailScreen(tripId: trip.id)),
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}
