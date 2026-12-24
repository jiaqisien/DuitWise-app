// This screen lets users create or edit a recurring expense schedule.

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
import '../../../../app/app_colours.dart';
import '../../../../app/app_styles.dart';
import '../../../../core/presentation/widgets/app_date_form_field.dart';
import '../../../../core/presentation/widgets/app_form_field_shadow.dart';
import '../../../../core/presentation/widgets/app_page_scaffold.dart';
import '../../../../core/presentation/widgets/receipt_form_panel.dart';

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
    final today = DateTime(now.year, now.month, now.day);
    final currentDueDate = DateTime(
      _nextDueAt.year,
      _nextDueAt.month,
      _nextDueAt.day,
    );

    final selectedDate = await showDatePicker(
      context: context,
      initialDate: currentDueDate.isBefore(today) ? today : currentDueDate,
      firstDate: today,
      lastDate: DateTime(today.year + 20),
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

    return AppPageScaffold(
      title: _isEditing ? 'Edit recurring expenses' : 'Add recurring expenses',
      onBack: () => Navigator.of(context).pop(),
      child: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 25, 24, 40),
          children: [
            ReceiptFormPanel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AppFormFieldShadow(
                    child: TextFormField(
                      controller: _titleController,
                      enabled: !isSaving,
                      maxLength: 100,
                      style: const TextStyle(
                        fontFamily: 'Farsan',
                        color: AppColours.ink,
                        fontSize: 18,
                        letterSpacing: 0.5,
                      ),
                      decoration: AppStyles.formFieldDecoration(
                        labelText: 'Title',
                      ),
                      validator: _validateTitle,
                    ),
                  ),
                  const SizedBox(height: 14),
                  AppFormFieldShadow(
                    child: TextFormField(
                      controller: _amountController,
                      enabled: !isSaving,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(
                          RegExp(r'^\d*\.?\d{0,2}'),
                        ),
                      ],
                      style: const TextStyle(
                        fontFamily: 'Farsan',
                        color: AppColours.ink,
                        fontSize: 18,
                        letterSpacing: 0.5,
                      ),
                      decoration: AppStyles.formFieldDecoration(
                        labelText: 'Expected amount',
                        prefixText: 'RM ',
                      ),
                      validator: _validateAmount,
                    ),
                  ),
                  const SizedBox(height: 26),
                  AppFormFieldShadow(
                    child: DropdownButtonFormField<String>(
                      initialValue: _categoryId,
                      isExpanded: true,
                      menuMaxHeight: 220,
                      style: const TextStyle(
                        fontFamily: 'Farsan',
                        color: AppColours.ink,
                        fontSize: 18,
                        letterSpacing: 0.5,
                      ),
                      decoration: AppStyles.formFieldDecoration(
                        labelText: 'Expense category',
                      ),
                      items: PredefinedTransactionCategories.expenses
                          .map(
                            (category) => DropdownMenuItem(
                              value: category.id,
                              child: Text(
                                category.name,
                                style: const TextStyle(
                                  fontFamily: 'Farsan',
                                  fontSize: 18,
                                ),
                              ),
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
                  ),
                  const SizedBox(height: 26),
                  AppFormFieldShadow(
                    child: DropdownButtonFormField<PaymentMethod>(
                      initialValue: _paymentMethod,
                      isExpanded: true,
                      style: const TextStyle(
                        fontFamily: 'Farsan',
                        color: AppColours.ink,
                        fontSize: 18,
                        letterSpacing: 0.5,
                      ),
                      decoration: AppStyles.formFieldDecoration(
                        labelText: 'Payment method',
                      ),
                      items: PaymentMethod.values
                          .map(
                            (method) => DropdownMenuItem(
                              value: method,
                              child: Text(
                                method.label,
                                style: const TextStyle(
                                  fontFamily: 'Farsan',
                                  fontSize: 18,
                                ),
                              ),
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
                  ),
                  const SizedBox(height: 15),
                  const Padding(
                    padding: EdgeInsets.only(left: 8),
                    child: Text(
                      'Repeat schedule',
                      style: TextStyle(
                        fontFamily: 'Farsan',
                        color: AppColours.ink,
                        fontSize: 20,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: AppFormFieldShadow(
                          child: TextFormField(
                            controller: _intervalController,
                            enabled: !isSaving,
                            keyboardType: TextInputType.number,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                            ],
                            style: const TextStyle(
                              fontFamily: 'Farsan',
                              color: AppColours.ink,
                              fontSize: 18,
                              letterSpacing: 0.5,
                            ),
                            decoration: AppStyles.formFieldDecoration(
                              labelText: 'Repeat every',
                            ),
                            validator: _validateInterval,
                            onChanged: (_) => setState(() {}),
                          ),
                        ),
                      ),
                      const SizedBox(width: 5),
                      Expanded(
                        child: AppFormFieldShadow(
                          child: DropdownButtonFormField<RecurringFrequency>(
                            initialValue: _frequency,
                            isExpanded: true,
                            style: const TextStyle(
                              fontFamily: 'Farsan',
                              color: AppColours.ink,
                              fontSize: 18,
                              letterSpacing: 0.5,
                            ),
                            decoration: AppStyles.formFieldDecoration(
                              labelText: 'Frequency',
                            ),
                            items: RecurringFrequency.values
                                .map(
                                  (frequency) => DropdownMenuItem(
                                    value: frequency,
                                    child: Text(
                                      frequency.unitLabel,
                                      style: const TextStyle(
                                        fontFamily: 'Farsan',
                                        fontSize: 18,
                                      ),
                                    ),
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
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: Text(
                      _frequency.description(interval),
                      style: const TextStyle(
                        fontFamily: 'Farsan',
                        color: AppColours.deleteRed,
                        fontSize: 16,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  AppDateFormField(
                    title: 'Next due date',
                    value: _formatDate(_nextDueAt),
                    onTap: isSaving ? null : _selectNextDueDate,
                  ),
                  const SizedBox(height: 26),
                  AppFormFieldShadow(
                    child: Container(
                      height: 36,
                      padding: const EdgeInsets.only(left: 18, right: 4),
                      decoration: BoxDecoration(
                        color: AppColours.white,
                        border: Border.all(color: AppColours.ink, width: 1),
                        borderRadius: BorderRadius.circular(19),
                      ),
                      child: Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Set an end date',
                              style: TextStyle(
                                fontFamily: 'Farsan',
                                color: AppColours.ink,
                                fontSize: 18,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ),
                          Transform.scale(
                            scale: 0.7,
                            child: Switch(
                              value: _hasEndDate,
                              materialTapTargetSize:
                                  MaterialTapTargetSize.shrinkWrap,
                              thumbColor: WidgetStateProperty.resolveWith((
                                states,
                              ) {
                                return states.contains(WidgetState.selected)
                                    ? AppColours.healthyGreen
                                    : AppColours.white;
                              }),
                              trackColor: const WidgetStatePropertyAll(
                                AppColours.progressTrack,
                              ),
                              trackOutlineColor: const WidgetStatePropertyAll(
                                AppColours.ink,
                              ),
                              onChanged: isSaving
                                  ? null
                                  : (value) {
                                      setState(() {
                                        _hasEndDate = value;
                                        _endAt = value
                                            ? (_endAt ?? _nextDueAt)
                                            : null;
                                      });
                                    },
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (_hasEndDate) ...[
                    const SizedBox(height: 26),
                    AppDateFormField(
                      title: 'End date',
                      value: _formatDate(_endAt ?? _nextDueAt),
                      onTap: isSaving ? null : _selectEndDate,
                    ),
                  ],
                  const SizedBox(height: 26),
                  AppFormFieldShadow(
                    child: TextFormField(
                      controller: _reminderController,
                      enabled: !isSaving,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      style: const TextStyle(
                        fontFamily: 'Farsan',
                        color: AppColours.ink,
                        fontSize: 18,
                        letterSpacing: 0.5,
                      ),
                      decoration: AppStyles.formFieldDecoration(
                        labelText: 'Remind me before',
                        suffixText: 'day(s)',
                      ),
                      validator: _validateReminderDays,
                    ),
                  ),
                  const SizedBox(height: 40),
                  FilledButton.icon(
                    onPressed: isSaving ? null : _save,
                    style: AppStyles.primaryActionButton,
                    icon: isSaving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.save_outlined, size: 17),
                    label: Text(
                      isSaving
                          ? 'Saving...'
                          : _isEditing
                          ? 'Update schedule'
                          : 'Save schedule',
                    ),
                  ),
                  const SizedBox(height: 26),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
