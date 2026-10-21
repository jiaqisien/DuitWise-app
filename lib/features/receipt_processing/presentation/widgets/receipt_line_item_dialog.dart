import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/presentation/formatters/money_input_parser.dart';
import '../../../personal_transactions/domain/entities/transaction_category.dart';
import '../../domain/entities/receipt_line_item.dart';
import '../../../../core/domain/constants/money_limits.dart';

class ReceiptLineItemDialog extends StatefulWidget {
  const ReceiptLineItemDialog({this.initialItem, super.key});

  final ReceiptLineItem? initialItem;

  @override
  State<ReceiptLineItemDialog> createState() => _ReceiptLineItemDialogState();
}

class _ReceiptLineItemDialogState extends State<ReceiptLineItemDialog> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;
  late final TextEditingController _quantityController;
  late final TextEditingController _unitAmountController;
  late String _categoryId;

  @override
  void initState() {
    super.initState();

    final item = widget.initialItem;

    _nameController = TextEditingController(text: item?.name ?? '');
    _quantityController = TextEditingController(
      text: item?.quantity.toString() ?? '1',
    );
    _unitAmountController = TextEditingController(
      text: item == null ? '' : (item.unitAmountMinor / 100).toStringAsFixed(2),
    );

    final initialCategory = item?.categoryId ?? 'expense_other';

    _categoryId =
        PredefinedTransactionCategories.expenses.any(
          (category) => category.id == initialCategory,
        )
        ? initialCategory
        : 'expense_other';
  }

  @override
  void dispose() {
    _nameController.dispose();
    _quantityController.dispose();
    _unitAmountController.dispose();
    super.dispose();
  }

  String? _validateName(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Enter the item name.';
    }

    return null;
  }

  String? _validateQuantity(String? value) {
    final quantity = int.tryParse(value ?? '');

    if (quantity == null || quantity <= 0) {
      return 'Enter a quantity greater than zero.';
    }

    return null;
  }

  String? _validateUnitAmount(String? value) {
    final amountMinor = MoneyInputParser.parseToMinorUnits(value ?? '');

    if (amountMinor == null || amountMinor < 0) {
      return 'Enter a valid unit amount.';
    }

    if (amountMinor > MoneyLimits.maximumMinorUnits) {
      return 'The unit amount cannot exceed ${MoneyLimits.maximumFormatted}.';
    }

    final quantity = int.tryParse(_quantityController.text);

    if (quantity != null && quantity > 0) {
      final subtotalMinor = amountMinor * quantity;

      if (subtotalMinor > MoneyLimits.maximumMinorUnits) {
        return 'The item subtotal cannot exceed ${MoneyLimits.maximumFormatted}.';
      }
    }

    return null;
  }

  void _saveItem() {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final quantity = int.parse(_quantityController.text);
    final unitAmountMinor = MoneyInputParser.parseToMinorUnits(
      _unitAmountController.text,
    )!;

    // The subtotal is recalculated after the user edits the item.
    final subtotalMinor = quantity * unitAmountMinor;

    final item = ReceiptLineItem(
      name: _nameController.text.trim(),
      quantity: quantity,
      unitAmountMinor: unitAmountMinor,
      subtotalMinor: subtotalMinor,
      categoryId: _categoryId,
      aiSuggested: false,
    );

    Navigator.of(context).pop(item);
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.initialItem != null;

    return AlertDialog(
      title: Text(isEditing ? 'Edit receipt item' : 'Add receipt item'),
      content: SizedBox(
        width: 420,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                    labelText: 'Item name',
                    border: OutlineInputBorder(),
                  ),
                  validator: _validateName,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _quantityController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: const InputDecoration(
                    labelText: 'Quantity',
                    border: OutlineInputBorder(),
                  ),
                  validator: _validateQuantity,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _unitAmountController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(
                      RegExp(r'^\d*\.?\d{0,2}'),
                    ),
                  ],
                  decoration: const InputDecoration(
                    labelText: 'Unit amount',
                    prefixText: 'RM ',
                    border: OutlineInputBorder(),
                  ),
                  validator: _validateUnitAmount,
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: _categoryId,
                  decoration: const InputDecoration(
                    labelText: 'Category',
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
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _saveItem,
          child: Text(isEditing ? 'Update item' : 'Add item'),
        ),
      ],
    );
  }
}
