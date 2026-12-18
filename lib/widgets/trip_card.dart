import 'package:flutter/material.dart';

import '../core/formatters.dart';
import '../data/models/trip.dart';

/// CUSTOM COMPONENT #3 - reusable trip summary card.
class TripCard extends StatelessWidget {
  const TripCard({super.key, required this.trip, required this.onTap});

  final Trip trip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final upcoming = trip.isUpcoming();
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              CircleAvatar(
                radius: 26,
                backgroundColor: upcoming ? scheme.primaryContainer : scheme.surfaceContainerHighest,
                child: Icon(
                  upcoming ? Icons.flight_takeoff_rounded : Icons.history_rounded,
                  color: upcoming ? scheme.onPrimaryContainer : scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(trip.name, style: text.titleMedium, maxLines: 1, overflow: TextOverflow.ellipsis),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Icon(Icons.place_outlined, size: 14, color: scheme.onSurfaceVariant),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            trip.destination,
                            style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${Fmt.range(trip.startDate, trip.endDate)}  |  ${trip.days} day${trip.days == 1 ? '' : 's'}',
                      style: text.bodySmall,
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text('Budget', style: text.labelSmall),
                  Text(Fmt.money(trip.budget), style: text.labelLarge),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
