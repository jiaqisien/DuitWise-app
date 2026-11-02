import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../app/app_colours.dart';
import '../../../../app/app_styles.dart';
import '../../../../core/domain/constants/money_limits.dart';
import '../../../../core/presentation/formatters/money_input_parser.dart';
import '../../../../core/presentation/widgets/app_form_field_shadow.dart';
import '../../../personal_transactions/domain/entities/transaction_category.dart';
import '../../domain/entities/receipt_line_item.dart';

class ReceiptLineItemDialog extends StatefulWidget {
  const ReceiptLineItemDialog({
    this.initialItem,
    super.key,
  });

  final ReceiptLineItem? initialItem;

  @override
  State<ReceiptLineItemDialog> createState() {
    return _ReceiptLineItemDialogState();
  }
}

class _ReceiptLineItemDialogState extends State<ReceiptLineItemDialog> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;
  late final TextEditingController _quantityController;
  late final TextEditingController _unitAmountController;
  late String _categoryId;

  static const TextStyle _fieldTextStyle = TextStyle(
    fontFamily: 'Farsan',
    color: AppColours.ink,
    fontSize: 18,
    letterSpacing: 0.5,
  );

  @override
  void initState() {
    super.initState();

    final item = widget.initialItem;

    _nameController = TextEditingController(
      text: item?.name ?? '',
    );

    _quantityController = TextEditingController(
      text: item?.quantity.toString() ?? '1',
    );

    _unitAmountController = TextEditingController(
      text: item == null
          ? ''
          : (item.unitAmountMinor / 100).toStringAsFixed(2),
    );

    final initialCategory = item?.categoryId ?? 'expense_other';

    _categoryId = PredefinedTransactionCategories.expenses.any(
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
    final amountMinor = MoneyInputParser.parseToMinorUnits(
      value ?? '',
    );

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

    return Dialog(
      backgroundColor: AppColours.paleYellow,
      shape: RoundedRectangleBorder(
        side: const BorderSide(
          color: AppColours.ink,
          width: 1,
        ),
        borderRadius: BorderRadius.circular(19),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          maxWidth: 340,
          maxHeight: 620,
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 14, 22, 34),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    tooltip: 'Close',
                    icon: const Icon(
                      Icons.close,
                      color: AppColours.ink,
                      size: 28,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  isEditing
                      ? 'Edit receipt item'
                      : 'Add receipt item',
                  style: const TextStyle(
                    fontFamily: 'Farsan',
                    color: AppColours.ink,
                    fontSize: 25,
                    letterSpacing: 0.75,
                  ),
                ),
                const SizedBox(height: 22),
                Flexible(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        AppFormFieldShadow(
                          child: TextFormField(
                            controller: _nameController,
                            style: _fieldTextStyle,
                            decoration: AppStyles.formFieldDecoration(
                              labelText: 'Item name',
                            ),
                            validator: _validateName,
                          ),
                        ),
                        const SizedBox(height: 26),
                        AppFormFieldShadow(
                          child: TextFormField(
                            controller: _quantityController,
                            style: _fieldTextStyle,
                            keyboardType: TextInputType.number,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                            ],
                            decoration: AppStyles.formFieldDecoration(
                              labelText: 'Quantity',
                            ),
                            validator: _validateQuantity,
                          ),
                        ),
                        const SizedBox(height: 26),
                        AppFormFieldShadow(
                          child: TextFormField(
                            controller: _unitAmountController,
                            style: _fieldTextStyle,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            inputFormatters: [
                              FilteringTextInputFormatter.allow(
                                RegExp(r'^\d*\.?\d{0,2}'),
                              ),
                            ],
                            decoration: AppStyles.formFieldDecoration(
                              labelText: 'Unit amount',
                              prefixText: 'RM ',
                            ),
                            validator: _validateUnitAmount,
                          ),
                        ),
                        const SizedBox(height: 26),
                        AppFormFieldShadow(
                          child: DropdownButtonFormField<String>(
                            initialValue: _categoryId,
                            isExpanded: true,
                            menuMaxHeight: 220,
                            style: _fieldTextStyle,
                            decoration: AppStyles.formFieldDecoration(
                              labelText: 'Category',
                            ),
                            items: PredefinedTransactionCategories.expenses.map(
                              (category) {
                                return DropdownMenuItem<String>(
                                  value: category.id,
                                  child: Text(
                                    category.name,
                                    overflow: TextOverflow.ellipsis,
                                    style: _fieldTextStyle,
                                  ),
                                );
                              },
                            ).toList(),
                            onChanged: (categoryId) {
                              if (categoryId != null) {
                                setState(() {
                                  _categoryId = categoryId;
                                });
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                OutlinedButton.icon(
                  onPressed: _saveItem,
                  style: AppStyles.primaryActionButton,
                  icon: Icon(
                    isEditing
                        ? Icons.save_outlined
                        : Icons.add,
                    size: 17,
                  ),
                  label: Text(
                    isEditing
                        ? 'Update item'
                        : 'Add item',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}