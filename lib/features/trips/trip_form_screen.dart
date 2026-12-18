import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../core/validators.dart';
import '../../data/models/trip.dart';
import '../../providers/providers.dart';
import '../../widgets/date_field.dart';

/// Create (trip == null) or edit (trip != null) a trip.
class TripFormScreen extends ConsumerStatefulWidget {
  const TripFormScreen({super.key, this.trip});

  final Trip? trip;

  @override
  ConsumerState<TripFormScreen> createState() => _TripFormScreenState();
}

class _TripFormScreenState extends ConsumerState<TripFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _destination;
  late final TextEditingController _budget;
  late final TextEditingController _notes;
  DateTime? _start;
  DateTime? _end;
  bool _submitted = false;
  bool _saving = false;

  bool get _isEdit => widget.trip != null;

  @override
  void initState() {
    super.initState();
    final t = widget.trip;
    _name = TextEditingController(text: t?.name ?? '');
    _destination = TextEditingController(text: t?.destination ?? '');
    _budget = TextEditingController(text: t == null ? '' : t.budget.toStringAsFixed(2));
    _notes = TextEditingController(text: t?.notes ?? '');
    _start = t?.startDate;
    _end = t?.endDate;
  }

  @override
  void dispose() {
    _name.dispose();
    _destination.dispose();
    _budget.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _submitted = true);
    final formOk = _formKey.currentState!.validate();
    final dateError = Validators.dateRange(_start, _end);
    if (!formOk || dateError != null) return;

    setState(() => _saving = true);
    final trip = Trip(
      id: widget.trip?.id ?? const Uuid().v4(),
      name: _name.text.trim(),
      destination: _destination.text.trim(),
      startDate: _start!,
      endDate: _end!,
      budget: double.parse(_budget.text.trim()),
      notes: _notes.text.trim(),
    );
    await ref.read(tripsProvider.notifier).save(trip);
    if (!mounted) return;
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(_isEdit ? 'Trip updated' : 'Trip created')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dateError = _submitted ? Validators.dateRange(_start, _end) : null;
    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? 'Edit trip' : 'New trip')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              TextFormField(
                controller: _name,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(labelText: 'Trip name', prefixIcon: Icon(Icons.title_rounded)),
                validator: (v) => Validators.required(v, field: 'Trip name') ?? Validators.maxLength(v, 60, field: 'Trip name'),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _destination,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(labelText: 'Destination (e.g. Ella, Galle)', prefixIcon: Icon(Icons.place_outlined)),
                validator: (v) => Validators.required(v, field: 'Destination') ?? Validators.maxLength(v, 60, field: 'Destination'),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: DateField(
                      label: 'Start date',
                      value: _start,
                      errorText: _submitted && _start == null ? 'Required' : null,
                      onChanged: (d) => setState(() {
                        _start = d;
                        if (_end != null && _end!.isBefore(d)) _end = d;
                      }),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: DateField(
                      label: 'End date',
                      value: _end,
                      firstDate: _start,
                      errorText: _submitted && _end == null ? 'Required' : null,
                      onChanged: (d) => setState(() => _end = d),
                    ),
                  ),
                ],
              ),
              if (dateError != null && _start != null && _end != null)
                Padding(
                  padding: const EdgeInsets.only(top: 6, left: 12),
                  child: Text(dateError, style: TextStyle(color: Theme.of(context).colorScheme.error, fontSize: 12)),
                ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _budget,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(labelText: 'Budget (LKR)', prefixIcon: Icon(Icons.payments_outlined)),
                validator: (v) => Validators.amount(v, allowZero: true),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _notes,
                maxLines: 4,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(labelText: 'Notes (optional)', alignLabelWithHint: true),
                validator: (v) => Validators.maxLength(v, 500, field: 'Notes'),
              ),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: _saving ? null : _save,
                icon: const Icon(Icons.check_rounded),
                label: Text(_isEdit ? 'Save changes' : 'Create trip'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
