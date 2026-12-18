import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../core/theme.dart';
import '../../core/validators.dart';
import '../../data/models/expense.dart';
import '../../data/models/trip.dart';
import '../../providers/providers.dart';
import '../../widgets/date_field.dart';

class ExpenseFormScreen extends ConsumerStatefulWidget {
  const ExpenseFormScreen({super.key, required this.trip, this.expense});

  final Trip trip;
  final Expense? expense;

  @override
  ConsumerState<ExpenseFormScreen> createState() => _ExpenseFormScreenState();
}

class _ExpenseFormScreenState extends ConsumerState<ExpenseFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _amount;
  late String _category;
  late DateTime _date;
  bool _saving = false;

  bool get _isEdit => widget.expense != null;

  @override
  void initState() {
    super.initState();
    final e = widget.expense;
    _title = TextEditingController(text: e?.title ?? '');
    _amount = TextEditingController(text: e == null ? '' : e.amount.toStringAsFixed(2));
    _category = e?.category ?? AppTheme.expenseCategories.first;
    // default date: today, clamped into the trip's range
    final now = DateTime.now();
    var d = e?.date ?? now;
    if (e == null) {
      if (d.isBefore(widget.trip.startDate)) d = widget.trip.startDate;
      if (d.isAfter(widget.trip.endDate)) d = widget.trip.endDate;
    }
    _date = d;
  }

  @override
  void dispose() {
    _title.dispose();
    _amount.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final expense = Expense(
      id: widget.expense?.id ?? const Uuid().v4(),
      tripId: widget.trip.id,
      title: _title.text.trim(),
      category: _category,
      amount: double.parse(_amount.text.trim()),
      date: _date,
    );
    await ref.read(expensesProvider(widget.trip.id).notifier).save(expense);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? 'Edit expense' : 'Add expense')),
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
                decoration: const InputDecoration(labelText: 'Description', prefixIcon: Icon(Icons.notes_rounded)),
                validator: (v) => Validators.required(v, field: 'Description') ?? Validators.maxLength(v, 60, field: 'Description'),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _amount,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Amount (LKR)', prefixIcon: Icon(Icons.payments_outlined)),
                validator: Validators.amount,
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                value: _category,
                decoration: const InputDecoration(labelText: 'Category', prefixIcon: Icon(Icons.category_outlined)),
                items: [
                  for (final c in AppTheme.expenseCategories)
                    DropdownMenuItem(
                      value: c,
                      child: Row(children: [Icon(AppTheme.categoryIcon(c), size: 18), const SizedBox(width: 10), Text(c)]),
                    ),
                ],
                onChanged: (v) => setState(() => _category = v ?? _category),
              ),
              const SizedBox(height: 16),
              DateField(
                label: 'Date',
                value: _date,
                onChanged: (d) => setState(() => _date = d),
              ),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: _saving ? null : _save,
                icon: const Icon(Icons.check_rounded),
                label: Text(_isEdit ? 'Save changes' : 'Add expense'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
