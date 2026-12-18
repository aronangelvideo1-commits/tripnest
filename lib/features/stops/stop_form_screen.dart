import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../core/validators.dart';
import '../../data/models/stop.dart';
import '../../data/models/trip.dart';
import '../../providers/providers.dart';

class StopFormScreen extends ConsumerStatefulWidget {
  const StopFormScreen({super.key, required this.trip, this.stop});

  final Trip trip;
  final Stop? stop;

  @override
  ConsumerState<StopFormScreen> createState() => _StopFormScreenState();
}

class _StopFormScreenState extends ConsumerState<StopFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _location;
  late final TextEditingController _day;
  late final TextEditingController _notes;
  String _time = '';
  bool _saving = false;

  bool get _isEdit => widget.stop != null;

  @override
  void initState() {
    super.initState();
    final s = widget.stop;
    _title = TextEditingController(text: s?.title ?? '');
    _location = TextEditingController(text: s?.location ?? '');
    _day = TextEditingController(text: '${s?.day ?? 1}');
    _notes = TextEditingController(text: s?.notes ?? '');
    _time = s?.time ?? '';
  }

  @override
  void dispose() {
    _title.dispose();
    _location.dispose();
    _day.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(context: context, initialTime: const TimeOfDay(hour: 9, minute: 0));
    if (picked != null) {
      setState(() {
        _time = '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
      });
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final stop = Stop(
      id: widget.stop?.id ?? const Uuid().v4(),
      tripId: widget.trip.id,
      title: _title.text.trim(),
      location: _location.text.trim(),
      day: int.parse(_day.text.trim()),
      time: _time,
      notes: _notes.text.trim(),
    );
    await ref.read(stopsProvider(widget.trip.id).notifier).save(stop);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? 'Edit stop' : 'Add stop')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              TextFormField(
                controller: _title,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(labelText: 'What are you doing?', prefixIcon: Icon(Icons.flag_outlined)),
                validator: (v) => Validators.required(v, field: 'Title') ?? Validators.maxLength(v, 60, field: 'Title'),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _location,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(labelText: 'Location (optional)', prefixIcon: Icon(Icons.place_outlined)),
                validator: (v) => Validators.maxLength(v, 80, field: 'Location'),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _day,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(labelText: 'Day (1-${widget.trip.days})', prefixIcon: const Icon(Icons.today_rounded)),
                      validator: (v) => Validators.positiveInt(v, min: 1, max: widget.trip.days, field: 'Day'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: _pickTime,
                      child: InputDecorator(
                        decoration: const InputDecoration(labelText: 'Time', prefixIcon: Icon(Icons.schedule_rounded)),
                        child: Text(_time.isEmpty ? 'Optional' : _time),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _notes,
                maxLines: 3,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(labelText: 'Notes (optional)', alignLabelWithHint: true),
                validator: (v) => Validators.maxLength(v, 300, field: 'Notes'),
              ),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: _saving ? null : _save,
                icon: const Icon(Icons.check_rounded),
                label: Text(_isEdit ? 'Save changes' : 'Add stop'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
