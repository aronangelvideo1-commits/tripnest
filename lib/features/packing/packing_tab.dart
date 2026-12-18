import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../data/models/packing_item.dart';
import '../../data/models/trip.dart';
import '../../providers/providers.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/empty_state.dart';

/// Creates a packing item (used by the "Add item" dialog of the trip screen).
Future<void> addPackingItem(WidgetRef ref, String tripId, String name) {
  return ref
      .read(packingProvider(tripId).notifier)
      .save(PackingItem(id: const Uuid().v4(), tripId: tripId, name: name));
}

class PackingTab extends ConsumerWidget {
  const PackingTab({super.key, required this.trip});

  final Trip trip;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(packingProvider(trip.id));
    return items.when(
      skipLoadingOnReload: true,
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => EmptyState(icon: Icons.error_outline, title: 'Could not load packing list', message: '$e'),
      data: (list) {
        if (list.isEmpty) {
          return const EmptyState(
            icon: Icons.checklist_rounded,
            title: 'Packing list is empty',
            message: 'Add items so you do not forget anything.',
          );
        }
        final packed = list.where((i) => i.packed).length;
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
          children: [
            Text('$packed of ${list.length} packed', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(value: packed / list.length, minHeight: 10),
            ),
            const SizedBox(height: 12),
            for (final item in list)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Dismissible(
                  key: ValueKey(item.id),
                  direction: DismissDirection.endToStart,
                  background: const DismissBackground(),
                  confirmDismiss: (_) => confirmDelete(context, title: 'Delete "${item.name}"?'),
                  onDismissed: (_) => ref.read(packingProvider(trip.id).notifier).remove(item.id),
                  child: Card(
                    child: CheckboxListTile(
                      value: item.packed,
                      title: Text(
                        item.name,
                        style: item.packed ? const TextStyle(decoration: TextDecoration.lineThrough) : null,
                      ),
                      controlAffinity: ListTileControlAffinity.leading,
                      onChanged: (v) => ref
                          .read(packingProvider(trip.id).notifier)
                          .save(item.copyWith(packed: v ?? false)),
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
