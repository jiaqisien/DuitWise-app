import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/presentation/formatters/money_input_parser.dart';
import '../../../personal_transactions/domain/entities/personal_transaction_enums.dart';
import '../../../personal_transactions/domain/entities/transaction_category.dart';
import '../../../personal_transactions/presentation/extensions/personal_transaction_display_extensions.dart';
import '../../application/recurring_expense_controller.dart';
import '../../domain/entities/recurring_expense.dart';
import '../../domain/entities/recurring_expense_enums.dart';
import '../extensions/recurring_frequency_display.dart';
import '../../../../core/domain/constants/money_limits.dart';

class RecurringExpenseFormScreen extends ConsumerStatefulWidget {
  const RecurringExpenseFormScreen({this.recurringExpense, super.key});

  final RecurringExpense? recurringExpense;

  @override
  ConsumerState<RecurringExpenseFormScreen> createState() =>
      _RecurringExpenseFormScreenState();
}

class _RecurringExpenseFormScreenState
    extends ConsumerState<RecurringExpenseFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _amountController = TextEditingController();
  final _intervalController = TextEditingController(text: '1');
  final _reminderController = TextEditingController(text: '1');

  late String _categoryId;
  PaymentMethod _paymentMethod = PaymentMethod.cash;
  RecurringFrequency _frequency = RecurringFrequency.monthly;
  DateTime _nextDueAt = DateTime.now();
  DateTime? _endAt;
  bool _hasEndDate = false;

  bool get _isEditing => widget.recurringExpense != null;

  @override
  void initState() {
    super.initState();

    final existing = widget.recurringExpense;

    _categoryId =
        existing?.categoryId ??
        PredefinedTransactionCategories.expenses.first.id;

    if (existing != null) {
      _titleController.text = existing.title;
      _amountController.text = existing.amount.majorUnits.toStringAsFixed(2);
      _intervalController.text = existing.interval.toString();
      _reminderController.text = existing.reminderDaysBefore.toString();
      _paymentMethod = existing.paymentMethod;
      _frequency = existing.frequency;
      _nextDueAt = existing.nextDueAt;
      _endAt = existing.endAt;
      _hasEndDate = existing.endAt != null;
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    _intervalController.dispose();
    _reminderController.dispose();
    super.dispose();
  }

  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');

    return '$day/$month/${date.year}';
  }

  Future<void> _selectNextDueDate() async {
    final now = DateTime.now();

    final selectedDate = await showDatePicker(
      context: context,
      initialDate: _nextDueAt,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year + 20),
    );

    if (selectedDate == null) {
      return;
    }

    setState(() {
      _nextDueAt = selectedDate;

      if (_endAt != null && _endAt!.isBefore(selectedDate)) {
        _endAt = selectedDate;
      }
    });
  }

  Future<void> _selectEndDate() async {
    final selectedDate = await showDatePicker(
      context: context,
      initialDate: _endAt ?? _nextDueAt,
      firstDate: _nextDueAt,
      lastDate: DateTime(_nextDueAt.year + 20),
    );

    if (selectedDate == null) {
      return;
    }

    setState(() {
      _endAt = selectedDate;
    });
  }

  String? _validateTitle(String? value) {
    final title = value?.trim() ?? '';

    if (title.isEmpty) {
      return 'Enter a title.';
    }

    if (title.length > 100) {
      return 'The title cannot exceed 100 characters.';
    }

    return null;
  }

  String? _validateAmount(String? value) {
    final amountMinor = MoneyInputParser.parseToMinorUnits(value ?? '');

    if (amountMinor == null) {
      return 'Enter a valid amount with up to two decimal places.';
    }

    if (amountMinor <= 0) {
      return 'The amount must be greater than zero.';
    }

    if (amountMinor > MoneyLimits.maximumMinorUnits) {
      return 'The amount cannot exceed ${MoneyLimits.maximumFormatted}.';
    }

    return null;
  }

  String? _validateInterval(String? value) {
    final interval = int.tryParse(value ?? '');

    if (interval == null || interval < 1) {
      return 'Enter at least 1.';
    }

    return null;
  }

  String? _validateReminderDays(String? value) {
    final reminderDays = int.tryParse(value ?? '');

    if (reminderDays == null || reminderDays < 0) {
      return 'Enter 0 or more days.';
    }

    return null;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final amountMinor = MoneyInputParser.parseToMinorUnits(
      _amountController.text,
    );
    final interval = int.tryParse(_intervalController.text);
    final reminderDays = int.tryParse(_reminderController.text);

    if (amountMinor == null || interval == null || reminderDays == null) {
      return;
    }

    final existing = widget.recurringExpense;

    final succeeded = existing == null
        ? await ref
              .read(recurringExpenseControllerProvider.notifier)
              .createRecurringExpense(
                title: _titleController.text,
                amountMinor: amountMinor,
                categoryId: _categoryId,
                paymentMethod: _paymentMethod,
                frequency: _frequency,
                interval: interval,
                nextDueAt: _nextDueAt,
                endAt: _hasEndDate ? _endAt : null,
                reminderDaysBefore: reminderDays,
              )
        : await ref
              .read(recurringExpenseControllerProvider.notifier)
              .updateRecurringExpense(
                originalRecurringExpense: existing,
                title: _titleController.text,
                amountMinor: amountMinor,
                categoryId: _categoryId,
                paymentMethod: _paymentMethod,
                frequency: _frequency,
                interval: interval,
                nextDueAt: _nextDueAt,
                endAt: _hasEndDate ? _endAt : null,
                reminderDaysBefore: reminderDays,
              );

    if (!mounted) {
      return;
    }

    if (succeeded) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isEditing
                ? 'Recurring expense updated successfully.'
                : 'Recurring expense created successfully.',
          ),
        ),
      );

      Navigator.of(context).pop(_isEditing);
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Unable to save the recurring expense. Please try again.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controllerState = ref.watch(recurringExpenseControllerProvider);
    final isSaving = controllerState.isLoading;
    final interval = int.tryParse(_intervalController.text) ?? 1;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _isEditing ? 'Edit recurring expense' : 'Add recurring expense',
        ),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              TextFormField(
                controller: _titleController,
                enabled: !isSaving,
                maxLength: 100,
                decoration: const InputDecoration(
                  labelText: 'Title',
                  border: OutlineInputBorder(),
                ),
                validator: _validateTitle,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _amountController,
                enabled: !isSaving,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
                ],
                decoration: const InputDecoration(
                  labelText: 'Expected amount',
                  prefixText: 'RM ',
                  border: OutlineInputBorder(),
                ),
                validator: _validateAmount,
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: _categoryId,
                decoration: const InputDecoration(
                  labelText: 'Expense category',
                  border: OutlineInputBorder(),
                ),
                items: PredefinedTransactionCategories.expenses
                    .map(
                      (category) => DropdownMenuItem(
                        value: category.id,
                        child: Text(category.name),
                      ),
                    )
                    .toList(),
                onChanged: isSaving
                    ? null
                    : (categoryId) {
                        if (categoryId != null) {
                          setState(() {
                            _categoryId = categoryId;
                          });
                        }
                      },
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<PaymentMethod>(
                initialValue: _paymentMethod,
                decoration: const InputDecoration(
                  labelText: 'Payment method',
                  border: OutlineInputBorder(),
                ),
                items: PaymentMethod.values
                    .map(
                      (method) => DropdownMenuItem(
                        value: method,
                        child: Text(method.label),
                      ),
                    )
                    .toList(),
                onChanged: isSaving
                    ? null
                    : (method) {
                        if (method != null) {
                          setState(() {
                            _paymentMethod = method;
                          });
                        }
                      },
              ),
              const SizedBox(height: 24),
              Text(
                'Repeat schedule',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _intervalController,
                      enabled: !isSaving,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: const InputDecoration(
                        labelText: 'Repeat every',
                        border: OutlineInputBorder(),
                      ),
                      validator: _validateInterval,
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: DropdownButtonFormField<RecurringFrequency>(
                      initialValue: _frequency,
                      decoration: const InputDecoration(
                        labelText: 'Frequency',
                        border: OutlineInputBorder(),
                      ),
                      items: RecurringFrequency.values
                          .map(
                            (frequency) => DropdownMenuItem(
                              value: frequency,
                              child: Text(frequency.unitLabel),
                            ),
                          )
                          .toList(),
                      onChanged: isSaving
                          ? null
                          : (frequency) {
                              if (frequency != null) {
                                setState(() {
                                  _frequency = frequency;
                                });
                              }
                            },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                _frequency.description(interval),
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
              const SizedBox(height: 16),
              ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 4,
                ),
                shape: RoundedRectangleBorder(
                  side: Divider.createBorderSide(context),
                  borderRadius: BorderRadius.circular(4),
                ),
                title: const Text('Next due date'),
                subtitle: Text(_formatDate(_nextDueAt)),
                trailing: const Icon(Icons.calendar_today_outlined),
                onTap: isSaving ? null : _selectNextDueDate,
              ),
              const SizedBox(height: 12),
              SwitchListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                title: const Text('Set an end date'),
                value: _hasEndDate,
                onChanged: isSaving
                    ? null
                    : (value) {
                        setState(() {
                          _hasEndDate = value;
                          _endAt = value ? (_endAt ?? _nextDueAt) : null;
                        });
                      },
              ),
              if (_hasEndDate) ...[
                const SizedBox(height: 12),
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 4,
                  ),
                  shape: RoundedRectangleBorder(
                    side: Divider.createBorderSide(context),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  title: const Text('End date'),
                  subtitle: Text(_formatDate(_endAt ?? _nextDueAt)),
                  trailing: const Icon(Icons.event_busy_outlined),
                  onTap: isSaving ? null : _selectEndDate,
                ),
              ],
              const SizedBox(height: 16),
              TextFormField(
                controller: _reminderController,
                enabled: !isSaving,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: const InputDecoration(
                  labelText: 'Remind me before',
                  suffixText: 'day(s)',
                  border: OutlineInputBorder(),
                ),
                validator: _validateReminderDays,
              ),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: isSaving ? null : _save,
                icon: isSaving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.save_outlined),
                label: Text(
                  isSaving
                      ? 'Saving...'
                      : _isEditing
                      ? 'Update schedule'
                      : 'Save schedule',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
