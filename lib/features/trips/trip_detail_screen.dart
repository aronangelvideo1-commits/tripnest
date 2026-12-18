import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/formatters.dart';
import '../../data/models/trip.dart';
import '../../providers/providers.dart';
import '../../widgets/budget_ring.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/sync_badge.dart';
import '../expenses/expense_form_screen.dart';
import '../expenses/expenses_tab.dart';
import '../packing/packing_tab.dart';
import '../stops/itinerary_tab.dart';
import '../stops/stop_form_screen.dart';
import 'trip_form_screen.dart';

class TripDetailScreen extends ConsumerStatefulWidget {
  const TripDetailScreen({super.key, required this.tripId});

  final String tripId;

  @override
  ConsumerState<TripDetailScreen> createState() => _TripDetailScreenState();
}

class _TripDetailScreenState extends ConsumerState<TripDetailScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 3, vsync: this)
      ..addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  Future<void> _delete(Trip trip) async {
    final ok = await confirmDelete(
      context,
      title: 'Delete "${trip.name}"?',
      message: 'Its itinerary, expenses and packing list will also be deleted.',
    );
    if (!ok) return;
    await ref.read(tripsProvider.notifier).remove(trip.id);
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _addPackingItem(Trip trip) async {
    final name = await showDialog<String>(
      context: context,
      builder: (_) => const _AddItemDialog(),
    );
    if (name != null) {
      await addPackingItem(ref, trip.id, name);
    }
  }

  void _onFab(Trip trip) {
    switch (_tabs.index) {
      case 0:
        Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => StopFormScreen(trip: trip)));
      case 1:
        Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => ExpenseFormScreen(trip: trip)));
      default:
        _addPackingItem(trip);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tripAsync = ref.watch(tripByIdProvider(widget.tripId));

    return tripAsync.when(
      skipLoadingOnReload: true,
      loading: () => Scaffold(
          appBar: AppBar(),
          body: const Center(child: CircularProgressIndicator())),
      error: (e, _) => Scaffold(
          appBar: AppBar(),
          body: EmptyState(
              icon: Icons.error_outline, title: 'Error', message: '$e')),
      data: (trip) {
        if (trip == null) {
          // Deleted here or on another device.
          return Scaffold(
            appBar: AppBar(),
            body: const EmptyState(
                icon: Icons.delete_outline,
                title: 'This trip no longer exists'),
          );
        }
        final expenses =
            ref.watch(expensesProvider(trip.id)).valueOrNull ?? const [];
        final spent = expenses.fold<double>(0, (s, e) => s + e.amount);
        final labels = ['Add stop', 'Add expense', 'Add item'];
        final icons = [
          Icons.add_location_alt_rounded,
          Icons.add_card_rounded,
          Icons.add_rounded
        ];

        return Scaffold(
          appBar: AppBar(
            title: Text(trip.name, overflow: TextOverflow.ellipsis),
            actions: [
              const SyncBadge(),
              IconButton(
                tooltip: 'Edit trip',
                icon: const Icon(Icons.edit_outlined),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => TripFormScreen(trip: trip)),
                ),
              ),
              IconButton(
                tooltip: 'Delete trip',
                icon: const Icon(Icons.delete_outline_rounded),
                onPressed: () => _delete(trip),
              ),
            ],
          ),
          body: Column(
            children: [
              _Header(trip: trip, spent: spent),
              TabBar(
                controller: _tabs,
                tabs: const [
                  Tab(icon: Icon(Icons.route_rounded), text: 'Itinerary'),
                  Tab(icon: Icon(Icons.receipt_long_rounded), text: 'Expenses'),
                  Tab(icon: Icon(Icons.checklist_rounded), text: 'Packing'),
                ],
              ),
              Expanded(
                child: TabBarView(
                  controller: _tabs,
                  children: [
                    ItineraryTab(trip: trip),
                    ExpensesTab(trip: trip),
                    PackingTab(trip: trip),
                  ],
                ),
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _onFab(trip),
            icon: Icon(icons[_tabs.index]),
            label: Text(labels[_tabs.index]),
          ),
        );
      },
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.trip, required this.spent});

  final Trip trip;
  final double spent;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final remaining = trip.budget - spent;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
      child: Row(
        children: [
          BudgetRing(
              spent: spent, budget: trip.budget, size: 104, strokeWidth: 11),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  const Icon(Icons.place_outlined, size: 18),
                  const SizedBox(width: 4),
                  Expanded(
                      child: Text(trip.destination, style: text.titleMedium)),
                ]),
                const SizedBox(height: 4),
                Text(
                    '${Fmt.range(trip.startDate, trip.endDate)}  |  ${trip.days} days',
                    style: text.bodySmall),
                const SizedBox(height: 8),
                Text('Budget ${Fmt.money(trip.budget)}',
                    style: text.bodyMedium),
                Text(
                  remaining >= 0
                      ? 'Left ${Fmt.money(remaining)}'
                      : 'Over by ${Fmt.money(-remaining)}',
                  style: text.labelLarge?.copyWith(
                      color: remaining >= 0 ? scheme.primary : scheme.error),
                ),
                if (trip.notes.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(trip.notes,
                      style: text.bodySmall,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Dialog owns its TextEditingController, so the controller is disposed only
/// after the dialog has fully left the widget tree (fixes the
/// "_dependents.isEmpty" assertion caused by disposing too early).
class _AddItemDialog extends StatefulWidget {
  const _AddItemDialog();

  @override
  State<_AddItemDialog> createState() => _AddItemDialogState();
}

class _AddItemDialogState extends State<_AddItemDialog> {
  final _controller = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    if (_formKey.currentState!.validate()) {
      Navigator.of(context).pop(_controller.text.trim());
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add packing item'),
      content: Form(
        key: _formKey,
        child: TextFormField(
          controller: _controller,
          autofocus: true,
          textCapitalization: TextCapitalization.sentences,
          textInputAction: TextInputAction.done,
          onFieldSubmitted: (_) => _submit(),
          decoration: const InputDecoration(labelText: 'Item (e.g. Sunscreen)'),
          validator: (v) => (v == null || v.trim().isEmpty)
              ? 'Enter an item name'
              : (v.trim().length > 40 ? 'Max 40 characters' : null),
        ),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel')),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(80, 40)),
          onPressed: _submit,
          child: const Text('Add'),
        ),
      ],
    );
  }
}
