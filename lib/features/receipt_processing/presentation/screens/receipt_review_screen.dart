import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../../../../core/presentation/formatters/money_input_parser.dart';
import '../../../personal_transactions/domain/entities/transaction_category.dart';
import '../../domain/entities/receipt_draft.dart';
import '../../domain/entities/receipt_line_item.dart';
import '../../domain/services/receipt_draft_validator.dart';
import '../widgets/receipt_line_item_dialog.dart';
import '../../../../core/domain/constants/money_limits.dart';
import '../../../../core/presentation/widgets/responsive_amount_text.dart';

class ReceiptReviewScreen extends StatefulWidget {
  const ReceiptReviewScreen({required this.draft, super.key});

  final ReceiptDraft draft;

  @override
  State<ReceiptReviewScreen> createState() => _ReceiptReviewScreenState();
}

class _ReceiptReviewScreenState extends State<ReceiptReviewScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _merchantController;
  late final TextEditingController _taxController;
  late final TextEditingController _serviceChargeController;

  late List<ReceiptLineItem> _lineItems;
  late DateTime? _transactionDate;
  late String _categoryId;

  @override
  void initState() {
    super.initState();

    final draft = widget.draft;

    _merchantController = TextEditingController(text: draft.merchantName);
    _taxController = TextEditingController(
      text: _moneyInputValue(draft.taxMinor),
    );
    _serviceChargeController = TextEditingController(
      text: _moneyInputValue(draft.serviceChargeMinor),
    );

    _lineItems = List<ReceiptLineItem>.from(draft.lineItems);
    _transactionDate = draft.transactionDate;

    _categoryId =
        PredefinedTransactionCategories.expenses.any(
          (category) => category.id == draft.categoryId,
        )
        ? draft.categoryId
        : 'expense_other';
  }

  @override
  void dispose() {
    _merchantController.dispose();
    _taxController.dispose();
    _serviceChargeController.dispose();
    super.dispose();
  }

  String _moneyInputValue(int amountMinor) {
    return (amountMinor / 100).toStringAsFixed(2);
  }

  String _formatMoney(int amountMinor) {
    return 'RM ${(amountMinor / 100).toStringAsFixed(2)}';
  }

  int get _subtotalMinor {
    return _lineItems.fold(0, (total, item) => total + item.subtotalMinor);
  }

  int get _taxMinor {
    return MoneyInputParser.parseToMinorUnits(_taxController.text) ?? 0;
  }

  int get _serviceChargeMinor {
    return MoneyInputParser.parseToMinorUnits(_serviceChargeController.text) ??
        0;
  }

  int get _totalMinor {
    return _subtotalMinor + _taxMinor + _serviceChargeMinor;
  }

  String? _validateMerchant(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Enter the merchant name.';
    }

    return null;
  }

  String? _validateAdditionalAmount(String? value) {
    final amountMinor = MoneyInputParser.parseToMinorUnits(value ?? '');

    if (amountMinor == null || amountMinor < 0) {
      return 'Enter a valid amount.';
    }

    if (amountMinor > MoneyLimits.maximumMinorUnits) {
      return 'The amount cannot exceed ${MoneyLimits.maximumFormatted}.';
    }

    return null;
  }

  Future<void> _selectDate() async {
    final today = DateTime.now();
    final currentDate = _transactionDate;

    final initialDate = currentDate != null && !currentDate.isAfter(today)
        ? currentDate
        : today;

    final selectedDate = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(2000),
      lastDate: today,
    );

    if (selectedDate != null) {
      setState(() {
        _transactionDate = selectedDate;
      });
    }
  }

  Future<void> _addItem() async {
    final item = await showDialog<ReceiptLineItem>(
      context: context,
      builder: (dialogContext) {
        return const ReceiptLineItemDialog();
      },
    );

    if (item != null) {
      setState(() {
        _lineItems.add(item);
      });
    }
  }

  Future<void> _editItem(int index) async {
    final updatedItem = await showDialog<ReceiptLineItem>(
      context: context,
      builder: (dialogContext) {
        return ReceiptLineItemDialog(initialItem: _lineItems[index]);
      },
    );

    if (updatedItem != null) {
      setState(() {
        _lineItems[index] = updatedItem;
      });
    }
  }

  void _removeItem(int index) {
    setState(() {
      _lineItems.removeAt(index);
    });
  }

  ReceiptDraft _buildCorrectedDraft() {
    // The subtotal and total are recalculated from the corrected values.
    return ReceiptDraft(
      merchantName: _merchantController.text.trim(),
      transactionDate: _transactionDate,
      lineItems: List<ReceiptLineItem>.unmodifiable(_lineItems),
      subtotalMinor: _subtotalMinor,
      taxMinor: _taxMinor,
      serviceChargeMinor: _serviceChargeMinor,
      totalMinor: _totalMinor,
      currency: 'MYR',
      categoryId: _categoryId,
      aiAssisted: true,
    );
  }

  Future<void> _confirmReceipt() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final correctedDraft = _buildCorrectedDraft();
    final errors = ReceiptDraftValidator.validate(correctedDraft);

    if (errors.isNotEmpty) {
      await showDialog<void>(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            title: const Text('Check receipt information'),
            content: SizedBox(
              width: 420,
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: errors.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  return Text('• ${errors[index]}');
                },
              ),
            ),
            actions: [
              FilledButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: const Text('Review'),
              ),
            ],
          );
        },
      );
      return;
    }

    if (mounted) {
      // Return the user-confirmed receipt to the previous screen.
      Navigator.of(context).pop(correctedDraft);
    }
  }

  @override
  Widget build(BuildContext context) {
    final dateText = _transactionDate == null
        ? 'Select transaction date'
        : DateFormat('dd MMM yyyy').format(_transactionDate!);

    return Scaffold(
      appBar: AppBar(title: const Text('Review receipt')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const Text(
                'Check the extracted information and correct any '
                'inaccurate details before confirming the receipt.',
              ),
              const SizedBox(height: 20),
              TextFormField(
                controller: _merchantController,
                decoration: const InputDecoration(
                  labelText: 'Merchant name',
                  border: OutlineInputBorder(),
                ),
                validator: _validateMerchant,
              ),
              const SizedBox(height: 16),
              InkWell(
                onTap: _selectDate,
                borderRadius: BorderRadius.circular(4),
                child: InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'Transaction date',
                    border: OutlineInputBorder(),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.calendar_today_outlined),
                      const SizedBox(width: 12),
                      Expanded(child: Text(dateText)),
                    ],
                  ),
                ),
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
                onChanged: (categoryId) {
                  if (categoryId != null) {
                    setState(() {
                      _categoryId = categoryId;
                    });
                  }
                },
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Receipt items',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  TextButton.icon(
                    onPressed: _addItem,
                    icon: const Icon(Icons.add),
                    label: const Text('Add item'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (_lineItems.isEmpty)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Text(
                      'No items were detected. Add at least one item '
                      'before confirming the receipt.',
                    ),
                  ),
                )
              else
                ...List.generate(_lineItems.length, (index) {
                  final item = _lineItems[index];
                  final categoryName = PredefinedTransactionCategories.nameFor(
                    item.categoryId,
                  );

                  return Card(
                    child: ListTile(
                      title: Text(item.name),
                      subtitle: Text(
                        '${item.quantity} x '
                        '${_formatMoney(item.unitAmountMinor)}\n'
                        '$categoryName',
                      ),
                      isThreeLine: true,
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          ResponsiveAmountText(
                            amount: _formatMoney(item.subtotalMinor),
                            maximumWidth: 100,
                          ),
                          IconButton(
                            onPressed: () => _editItem(index),
                            tooltip: 'Edit item',
                            icon: const Icon(Icons.edit_outlined),
                          ),
                          IconButton(
                            onPressed: () => _removeItem(index),
                            tooltip: 'Remove item',
                            icon: const Icon(Icons.delete_outline),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              const SizedBox(height: 24),
              Text(
                'Amount summary',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              _AmountRow(
                label: 'Subtotal',
                value: _formatMoney(_subtotalMinor),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _taxController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
                ],
                decoration: const InputDecoration(
                  labelText: 'Tax',
                  prefixText: 'RM ',
                  border: OutlineInputBorder(),
                ),
                validator: _validateAdditionalAmount,
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _serviceChargeController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
                ],
                decoration: const InputDecoration(
                  labelText: 'Service charge',
                  prefixText: 'RM ',
                  border: OutlineInputBorder(),
                ),
                validator: _validateAdditionalAmount,
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 16),
              _AmountRow(
                label: 'Total',
                value: _formatMoney(_totalMinor),
                emphasised: true,
              ),
              const SizedBox(height: 20),
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.auto_awesome_outlined),
                      SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'This information was extracted with AI. '
                          'Please verify it before saving.',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: _confirmReceipt,
                icon: const Icon(Icons.check),
                label: const Text('Confirm receipt'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AmountRow extends StatelessWidget {
  const _AmountRow({
    required this.label,
    required this.value,
    this.emphasised = false,
  });

  final String label;
  final String value;
  final bool emphasised;

  @override
  Widget build(BuildContext context) {
    final style = emphasised
        ? Theme.of(context).textTheme.titleMedium
        : Theme.of(context).textTheme.bodyLarge;

    return Row(
      children: [
        Expanded(child: Text(label, style: style)),
        ResponsiveAmountText(amount: value, maximumWidth: 140, style: style),
      ],
    );
  }
}
