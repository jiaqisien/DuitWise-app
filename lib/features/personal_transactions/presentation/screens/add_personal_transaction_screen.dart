import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/presentation/formatters/money_input_parser.dart';
import '../../application/personal_transaction_controller.dart';
import '../../domain/entities/personal_transaction_enums.dart';
import '../../domain/entities/transaction_category.dart';
import '../extensions/personal_transaction_display_extensions.dart';
import '../../domain/entities/personal_transaction.dart';
import '../../../expense_categorisation/application/expense_category_controller.dart';
import '../../../../app/router.dart';
import '../../../receipt_processing/domain/entities/receipt_draft.dart';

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
  late bool _aiAssisted;
  late PersonalTransactionSource _source;

  @override
  void initState() {
    super.initState();

    final existingTransaction = widget.transaction;

    _type = existingTransaction?.type ?? widget.initialType;
    _categoryId =
        existingTransaction?.categoryId ??
        PredefinedTransactionCategories.forType(_type).first.id;

    _aiAssisted = existingTransaction?.aiAssisted ?? false;
    _source = existingTransaction?.source ?? PersonalTransactionSource.manual;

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
      _aiAssisted = false;
      _source = PersonalTransactionSource.manual;
    });

    ref.read(expenseCategoryControllerProvider.notifier).clearSuggestion();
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

  Future<void> _requestCategorySuggestion() async {
    if (_type != PersonalTransactionType.expense) {
      return;
    }

    final amountMinor = MoneyInputParser.parseToMinorUnits(
      _amountController.text,
    );

    if (amountMinor == null || amountMinor <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Enter a valid expense amount before requesting a suggestion.',
          ),
        ),
      );
      return;
    }

    final note = _noteController.text.trim();

    if (note.length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Enter a short note describing the expense first.'),
        ),
      );
      return;
    }

    final suggestion = await ref
        .read(expenseCategoryControllerProvider.notifier)
        .suggestCategory(
          amountMinor: amountMinor,
          paymentMethod: _paymentMethod.name,
          note: note,
        );

    if (!mounted) {
      return;
    }

    if (suggestion == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Unable to suggest a category. '
            'You can select one manually or try again.',
          ),
        ),
      );
      return;
    }

    final categoryName = PredefinedTransactionCategories.nameFor(
      suggestion.categoryId,
    );

    final applySuggestion = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Category suggestion'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                categoryName,
                style: Theme.of(dialogContext).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              Text(suggestion.reason),
              const SizedBox(height: 12),
              const Text(
                'You can apply this suggestion and still change '
                'the category before saving.',
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop(false);
              },
              child: const Text('Keep current'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.of(dialogContext).pop(true);
              },
              child: const Text('Apply suggestion'),
            ),
          ],
        );
      },
    );

    if (applySuggestion != true || !mounted) {
      return;
    }

    setState(() {
      _categoryId = suggestion.categoryId;
      _aiAssisted = true;
    });
  }

  Future<void> _openReceiptScanner() async {
    final receipt = await context.push<ReceiptDraft>(AppRoutes.scanReceipt);

    if (receipt == null || !mounted) {
      return;
    }

    setState(() {
      // Fill the expense form with the user-confirmed receipt values.
      _amountController.text = (receipt.totalMinor / 100).toStringAsFixed(2);
      _occurredAt = receipt.transactionDate ?? DateTime.now();
      _categoryId = receipt.categoryId;
      _aiAssisted = receipt.aiAssisted;
      _source = PersonalTransactionSource.receipt;

      if (_noteController.text.trim().isEmpty) {
        _noteController.text = receipt.merchantName;
      }
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'The confirmed receipt details were added to the expense form.',
        ),
      ),
    );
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
              .createTransaction(
                type: _type,
                amountMinor: amountMinor,
                occurredAt: _occurredAt,
                categoryId: _categoryId,
                paymentMethod: _paymentMethod,
                source: _source,
                aiAssisted:
                    _type == PersonalTransactionType.expense && _aiAssisted,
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
                aiAssisted:
                    _type == PersonalTransactionType.expense && _aiAssisted,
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
    final suggestionState = ref.watch(expenseCategoryControllerProvider);
    final isSuggesting = suggestionState.isLoading;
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
              if (_type == PersonalTransactionType.expense && !_isEditing) ...[
                OutlinedButton.icon(
                  onPressed: isSaving ? null : _openReceiptScanner,
                  icon: const Icon(Icons.document_scanner_outlined),
                  label: const Text('Scan receipt'),
                ),
                const SizedBox(height: 8),
                Text(
                  'DuitWise will return the confirmed receipt details '
                  'to this expense form.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 20),
              ],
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
              if (_type == PersonalTransactionType.expense) ...[
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: isSaving || isSuggesting
                      ? null
                      : _requestCategorySuggestion,
                  icon: isSuggesting
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.auto_awesome_outlined),
                  label: Text(
                    isSuggesting
                        ? 'Getting suggestion...'
                        : 'Suggest category with AI',
                  ),
                ),
                if (_aiAssisted) ...[
                  const SizedBox(height: 8),
                  const Row(
                    children: [
                      Icon(
                        Icons.check_circle_outline,
                        size: 18,
                        color: Colors.green,
                      ),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'AI suggestion applied. '
                          'You can still change the category.',
                        ),
                      ),
                    ],
                  ),
                ],
              ],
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
