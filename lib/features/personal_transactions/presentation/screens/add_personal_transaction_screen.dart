import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/presentation/formatters/money_input_parser.dart';
import '../../application/personal_transaction_controller.dart';
import '../../domain/entities/personal_transaction_enums.dart';
import '../../domain/entities/transaction_category.dart';
import '../extensions/personal_transaction_display_extensions.dart';
import '../../domain/entities/personal_transaction.dart';

class AddPersonalTransactionScreen extends ConsumerStatefulWidget {
  const AddPersonalTransactionScreen({
    required this.initialType,
    this.transaction,
    super.key,
  });

  final PersonalTransactionType initialType;
  final PersonalTransaction? transaction;

  @override
  ConsumerState<AddPersonalTransactionScreen> createState() =>
      _AddPersonalTransactionScreenState();
}

class _AddPersonalTransactionScreenState
    extends ConsumerState<AddPersonalTransactionScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();

  late PersonalTransactionType _type;
  PaymentMethod _paymentMethod = PaymentMethod.cash;
  DateTime _occurredAt = DateTime.now();

  late String _categoryId;

  @override
  void initState() {
    super.initState();

    final existingTransaction = widget.transaction;

    _type = existingTransaction?.type ?? widget.initialType;
    _categoryId =
        existingTransaction?.categoryId ??
        PredefinedTransactionCategories.forType(_type).first.id;

    if (existingTransaction != null) {
      _amountController.text = existingTransaction.amount.majorUnits
          .toStringAsFixed(2);
      _noteController.text = existingTransaction.note ?? '';
      _paymentMethod = existingTransaction.paymentMethod;
      _occurredAt = existingTransaction.occurredAt;
    }
  }

  bool get _isEditing => widget.transaction != null;

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  void _changeTransactionType(PersonalTransactionType type) {
    setState(() {
      _type = type;
      _categoryId = PredefinedTransactionCategories.forType(type).first.id;
    });
  }

  Future<void> _selectDate() async {
    final selectedDate = await showDatePicker(
      context: context,
      initialDate: _occurredAt,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );

    if (selectedDate == null) {
      return;
    }

    setState(() {
      _occurredAt = selectedDate;
    });
  }

  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');

    return '$day/$month/${date.year}';
  }

  String? _validateAmount(String? value) {
    final amountMinor = MoneyInputParser.parseToMinorUnits(value ?? '');

    if (amountMinor == null) {
      return 'Enter a valid amount with up to two decimal places.';
    }

    if (amountMinor <= 0) {
      return 'The amount must be greater than zero.';
    }

    return null;
  }

  Future<void> _saveTransaction() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final amountMinor = MoneyInputParser.parseToMinorUnits(
      _amountController.text,
    );

    if (amountMinor == null) {
      return;
    }

    final existingTransaction = widget.transaction;

    final succeeded = existingTransaction == null
        ? await ref
              .read(personalTransactionControllerProvider.notifier)
              .createManualTransaction(
                type: _type,
                amountMinor: amountMinor,
                occurredAt: _occurredAt,
                categoryId: _categoryId,
                paymentMethod: _paymentMethod,
                note: _noteController.text,
              )
        : await ref
              .read(personalTransactionControllerProvider.notifier)
              .updateTransaction(
                originalTransaction: existingTransaction,
                type: _type,
                amountMinor: amountMinor,
                occurredAt: _occurredAt,
                categoryId: _categoryId,
                paymentMethod: _paymentMethod,
                note: _noteController.text,
              );

    if (!mounted) {
      return;
    }

    if (succeeded) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isEditing
                ? 'Transaction updated successfully.'
                : '${_type.label} recorded successfully.',
          ),
        ),
      );

      Navigator.of(context).pop(_isEditing);
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Unable to save the transaction. Please try again.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controllerState = ref.watch(personalTransactionControllerProvider);
    final isSaving = controllerState.isLoading;
    final categories = PredefinedTransactionCategories.forType(_type);

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit transaction' : 'Add transaction'),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text(
                'Transaction type',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              SegmentedButton<PersonalTransactionType>(
                segments: PersonalTransactionType.values
                    .map(
                      (type) => ButtonSegment(
                        value: type,
                        label: Text(type.label),
                        icon: Icon(
                          type == PersonalTransactionType.income
                              ? Icons.arrow_downward
                              : Icons.arrow_upward,
                        ),
                      ),
                    )
                    .toList(),
                selected: {_type},
                onSelectionChanged: isSaving
                    ? null
                    : (selection) {
                        _changeTransactionType(selection.first);
                      },
              ),
              const SizedBox(height: 20),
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
                  labelText: 'Amount',
                  prefixText: 'RM ',
                  border: OutlineInputBorder(),
                ),
                validator: _validateAmount,
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                key: ValueKey(_type),
                initialValue: _categoryId,
                decoration: const InputDecoration(
                  labelText: 'Category',
                  border: OutlineInputBorder(),
                ),
                items: categories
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
                title: const Text('Transaction date'),
                subtitle: Text(_formatDate(_occurredAt)),
                trailing: const Icon(Icons.calendar_today_outlined),
                onTap: isSaving ? null : _selectDate,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _noteController,
                enabled: !isSaving,
                maxLength: 200,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Notes (optional)',
                  alignLabelWithHint: true,
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: isSaving ? null : _saveTransaction,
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
                      ? 'Update transaction'
                      : 'Save transaction',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
