// This screen lets users review, edit and confirm receipt items and totals.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../../../../app/app_colours.dart';
import '../../../../app/app_styles.dart';
import '../../../../core/domain/constants/money_limits.dart';
import '../../../../core/presentation/formatters/money_input_parser.dart';
import '../../../../core/presentation/widgets/app_date_form_field.dart';
import '../../../../core/presentation/widgets/app_form_field_shadow.dart';
import '../../../../core/presentation/widgets/app_page_scaffold.dart';
import '../../../../core/presentation/widgets/receipt_form_panel.dart';
import '../../../../core/presentation/widgets/responsive_amount_text.dart';
import '../../../personal_transactions/domain/entities/transaction_category.dart';
import '../../domain/entities/receipt_draft.dart';
import '../../domain/entities/receipt_line_item.dart';
import '../../domain/services/receipt_draft_validator.dart';
import '../widgets/receipt_line_item_dialog.dart';

const _fieldTextStyle = TextStyle(
  fontFamily: 'Farsan',
  color: AppColours.ink,
  fontSize: 18,
  letterSpacing: 0.5,
);

class ReceiptReviewScreen extends StatefulWidget {
  const ReceiptReviewScreen({required this.draft, super.key});

  final ReceiptDraft draft;

  @override
  State<ReceiptReviewScreen> createState() => _ReceiptReviewScreenState();
}

class _ReceiptReviewScreenState extends State<ReceiptReviewScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _merchantController;
  late final TextEditingController _discountController;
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
    _discountController = TextEditingController(
      text: _moneyInputValue(draft.discountMinor),
    );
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
    _discountController.dispose();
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

  String _formatDate(DateTime date) {
    return DateFormat('dd/MM/yyyy').format(date);
  }

  int get _subtotalMinor {
    return _lineItems.fold(0, (total, item) => total + item.subtotalMinor);
  }

  int get _taxMinor {
    return MoneyInputParser.parseToMinorUnits(_taxController.text) ?? 0;
  }

  int get _discountMinor {
    return MoneyInputParser.parseToMinorUnits(_discountController.text) ?? 0;
  }

  int get _serviceChargeMinor {
    return MoneyInputParser.parseToMinorUnits(_serviceChargeController.text) ??
        0;
  }

  int get _totalMinor {
    return _subtotalMinor - _discountMinor + _taxMinor + _serviceChargeMinor;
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
      builder: (dialogContext) => const ReceiptLineItemDialog(),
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
    return ReceiptDraft(
      merchantName: _merchantController.text.trim(),
      transactionDate: _transactionDate,
      lineItems: List<ReceiptLineItem>.unmodifiable(_lineItems),
      subtotalMinor: _subtotalMinor,
      discountMinor: _discountMinor,
      taxMinor: _taxMinor,
      serviceChargeMinor: _serviceChargeMinor,
      totalMinor: _totalMinor,
      currency: 'MYR',
      categoryId: _categoryId,
      aiAssisted: widget.draft.aiAssisted,
    );
  }

  Future<void> _confirmReceipt() async {
    final formIsValid = _formKey.currentState!.validate();
    final correctedDraft = _buildCorrectedDraft();
    final errors = ReceiptDraftValidator.validate(correctedDraft);

    if (!formIsValid && errors.isEmpty) {
      errors.add('Check the highlighted fields.');
    }

    if (errors.isNotEmpty) {
      await showDialog<void>(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            backgroundColor: AppColours.paleYellow,
            clipBehavior: Clip.antiAlias,
            insetPadding: const EdgeInsets.symmetric(
              horizontal: 24,
              vertical: 16,
            ),
            scrollable: true,
            shape: RoundedRectangleBorder(
              side: const BorderSide(color: AppColours.ink, width: 1),
              borderRadius: BorderRadius.circular(19),
            ),
            title: const Text(
              'Check receipt information',
              style: TextStyle(
                fontFamily: 'Farsan',
                color: AppColours.ink,
                fontSize: 25,
              ),
            ),
            content: SizedBox(
              width: 320,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var index = 0; index < errors.length; index++) ...[
                    Text('• ${errors[index]}', style: _fieldTextStyle),
                    if (index != errors.length - 1)
                      const SizedBox(height: 8),
                  ],
                ],
              ),
            ),
            actions: [
              SizedBox(
                width: 100,
                child: FilledButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  style: AppStyles.primaryActionButton,
                  child: const Text('Review'),
                ),
              ),
            ],
          );
        },
      );
      return;
    }

    if (mounted) {
      Navigator.of(context).pop(correctedDraft);
    }
  }

  @override
  Widget build(BuildContext context) {
    final dateText = _transactionDate == null
        ? 'Select transaction date'
        : _formatDate(_transactionDate!);

    return AppPageScaffold(
      title: 'Receipt item details',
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
                  const Padding(
                    padding: EdgeInsets.only(left: 8),
                    child: Text(
                      'Transaction information',
                      style: TextStyle(
                        fontFamily: 'Farsan',
                        color: AppColours.ink,
                        fontSize: 25,
                        letterSpacing: 0.75,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  AppFormFieldShadow(
                    child: TextFormField(
                      controller: _merchantController,
                      style: _fieldTextStyle,
                      decoration: AppStyles.formFieldDecoration(
                        labelText: 'Merchant name',
                      ),
                      validator: _validateMerchant,
                    ),
                  ),
                  const SizedBox(height: 26),
                  AppDateFormField(
                    title: 'Transaction date',
                    value: dateText,
                    onTap: _selectDate,
                  ),
                  const SizedBox(height: 26),
                  AppFormFieldShadow(
                    child: DropdownButtonFormField<String>(
                      initialValue: _categoryId,
                      isExpanded: true,
                      menuMaxHeight: 220,
                      style: _fieldTextStyle,
                      decoration: AppStyles.formFieldDecoration(
                        labelText: 'Expense category',
                      ),
                      items: PredefinedTransactionCategories.expenses.map((
                        category,
                      ) {
                        return DropdownMenuItem(
                          value: category.id,
                          child: Text(
                            category.name,
                            style: const TextStyle(
                              fontFamily: 'Farsan',
                              fontSize: 18,
                            ),
                          ),
                        );
                      }).toList(),
                      onChanged: (categoryId) {
                        if (categoryId != null) {
                          setState(() {
                            _categoryId = categoryId;
                          });
                        }
                      },
                    ),
                  ),
                  const SizedBox(height: 30),
                  Row(
                    children: [
                      const Expanded(
                        child: Padding(
                          padding: EdgeInsets.only(left: 8),
                          child: Text(
                            'Expense items',
                            style: TextStyle(
                              fontFamily: 'Farsan',
                              color: AppColours.ink,
                              fontSize: 20,
                              letterSpacing: 0.75,
                            ),
                          ),
                        ),
                      ),
                      SizedBox(
                        width: 115,
                        child: OutlinedButton.icon(
                          onPressed: _addItem,
                          style: AppStyles.primaryActionButton,
                          icon: const Icon(Icons.add, size: 17),
                          label: const Text('Add item'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (_lineItems.isEmpty)
                    const _EmptyReceiptItems()
                  else
                    ...List.generate(_lineItems.length, (index) {
                      return Padding(
                        padding: EdgeInsets.only(
                          bottom: index == _lineItems.length - 1 ? 0 : 12,
                        ),
                        child: _ReceiptItemCard(
                          item: _lineItems[index],
                          onEdit: () => _editItem(index),
                          onDelete: () => _removeItem(index),
                        ),
                      );
                    }),
                  const SizedBox(height: 30),
                  const Padding(
                    padding: EdgeInsets.only(left: 8),
                    child: Text(
                      'Amount summary',
                      style: TextStyle(
                        fontFamily: 'Farsan',
                        color: AppColours.ink,
                        fontSize: 20,
                        letterSpacing: 0.75,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  _AmountRow(
                    label: 'Subtotal',
                    value: _formatMoney(_subtotalMinor),
                    emphasised: true,
                  ),
                  const SizedBox(height: 20),
                  AppFormFieldShadow(
                    child: TextFormField(
                      controller: _discountController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(
                          RegExp(r'^\d*\.?\d{0,2}'),
                        ),
                      ],
                      style: _fieldTextStyle,
                      decoration: AppStyles.formFieldDecoration(
                        labelText: 'Discount',
                        prefixText: 'RM ',
                      ),
                      validator: _validateAdditionalAmount,
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                  const SizedBox(height: 26),
                  AppFormFieldShadow(
                    child: TextFormField(
                      controller: _taxController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(
                          RegExp(r'^\d*\.?\d{0,2}'),
                        ),
                      ],
                      style: _fieldTextStyle,
                      decoration: AppStyles.formFieldDecoration(
                        labelText: 'Tax',
                        prefixText: 'RM ',
                      ),
                      validator: _validateAdditionalAmount,
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                  const SizedBox(height: 26),
                  AppFormFieldShadow(
                    child: TextFormField(
                      controller: _serviceChargeController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(
                          RegExp(r'^\d*\.?\d{0,2}'),
                        ),
                      ],
                      style: _fieldTextStyle,
                      decoration: AppStyles.formFieldDecoration(
                        labelText: 'Service charge',
                        prefixText: 'RM ',
                      ),
                      validator: _validateAdditionalAmount,
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                  const SizedBox(height: 25),
                  _AmountRow(
                    label: 'Total',
                    value: _formatMoney(_totalMinor),
                    emphasised: true,
                  ),
                  if (widget.draft.aiAssisted) ...[
                    const SizedBox(height: 20),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 8),
                      child: Text(
                        'This information was extracted with AI. Please verify it before saving.',
                        softWrap: true,
                        style: _fieldTextStyle,
                      ),
                    ),
                  ],
                  const SizedBox(height: 36),
                  FilledButton.icon(
                    onPressed: _confirmReceipt,
                    style: AppStyles.primaryActionButton,
                    icon: const Icon(Icons.check, size: 17),
                    label: const Text('Apply item details'),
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

class _EmptyReceiptItems extends StatelessWidget {
  const _EmptyReceiptItems();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColours.white,
        border: Border.all(color: AppColours.ink, width: 1),
        borderRadius: BorderRadius.circular(19),
      ),
      child: const Row(
        children: [
          Icon(Icons.receipt_long_outlined, color: AppColours.ink, size: 22),
          SizedBox(width: 12),
          Expanded(
            child: Text(
              'No items added. Add at least one item before confirming the receipt.',
              softWrap: true,
              style: _fieldTextStyle,
            ),
          ),
        ],
      ),
    );
  }
}

class _ReceiptItemCard extends StatelessWidget {
  const _ReceiptItemCard({
    required this.item,
    required this.onEdit,
    required this.onDelete,
  });

  final ReceiptLineItem item;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  String _formatMoney(int amountMinor) {
    return 'RM ${(amountMinor / 100).toStringAsFixed(2)}';
  }

  @override
  Widget build(BuildContext context) {
    final categoryName = PredefinedTransactionCategories.nameFor(
      item.categoryId,
    );

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 8, 8),
      decoration: AppStyles.outlinedSurface(color: AppColours.white),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            item.name,
            softWrap: true,
            style: const TextStyle(
              fontFamily: 'Farsan',
              color: AppColours.ink,
              fontSize: 18,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            '${item.quantity} × ${_formatMoney(item.unitAmountMinor)}',
            style: _fieldTextStyle,
          ),
          Text(
            categoryName,
            softWrap: true,
            style: const TextStyle(
              fontFamily: 'Farsan',
              color: AppColours.mutedText,
              fontSize: 15,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: ResponsiveAmountText(
                  amount: _formatMoney(item.subtotalMinor),
                  maximumWidth: 140,
                  style: const TextStyle(
                    fontFamily: 'Farsan',
                    color: AppColours.ink,
                    fontSize: 18,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
              IconButton(
                onPressed: onEdit,
                tooltip: 'Edit item',
                visualDensity: VisualDensity.compact,
                icon: const Icon(
                  Icons.edit_outlined,
                  color: AppColours.ink,
                  size: 19,
                ),
              ),
              IconButton(
                onPressed: onDelete,
                tooltip: 'Remove item',
                visualDensity: VisualDensity.compact,
                icon: const Icon(
                  Icons.delete_outline,
                  color: AppColours.deleteRed,
                  size: 19,
                ),
              ),
            ],
          ),
        ],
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
    final fontSize = emphasised ? 20.0 : 18.0;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      decoration: BoxDecoration(
        color: emphasised ? AppColours.healthyGreen : AppColours.white,
        border: Border.all(color: AppColours.ink, width: 1),
        borderRadius: BorderRadius.circular(19),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontFamily: 'Farsan',
                color: AppColours.ink,
                fontSize: fontSize,
                letterSpacing: 0.5,
              ),
            ),
          ),
          ResponsiveAmountText(
            amount: value,
            maximumWidth: 150,
            style: TextStyle(
              fontFamily: 'Farsan',
              color: AppColours.ink,
              fontSize: fontSize,
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
    );
  }
}
