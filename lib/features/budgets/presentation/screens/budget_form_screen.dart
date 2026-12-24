// This screen lets users create or edit a budget.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/presentation/formatters/money_input_parser.dart';
import '../../../personal_transactions/domain/entities/transaction_category.dart';
import '../../application/budget_controller.dart';
import '../../domain/entities/budget.dart';
import '../../domain/entities/budget_enums.dart';
import '../../domain/services/budget_period_calculator.dart';
import '../extensions/budget_display_extensions.dart';
import '../../../../core/domain/constants/money_limits.dart';
import '../../../../app/app_colours.dart';
import '../../../../app/app_styles.dart';
import '../../../../core/presentation/widgets/app_page_scaffold.dart';
import '../../../../core/presentation/widgets/receipt_form_panel.dart';
import '../../../../core/presentation/widgets/app_form_field_shadow.dart';
import '../../../../core/presentation/widgets/app_date_form_field.dart';

class BudgetFormScreen extends ConsumerStatefulWidget {
  const BudgetFormScreen({this.budget, super.key});

  final Budget? budget;

  @override
  ConsumerState<BudgetFormScreen> createState() => _BudgetFormScreenState();
}

class _BudgetFormScreenState extends ConsumerState<BudgetFormScreen> {
  static const _allCategories = 'all';

  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _limitController = TextEditingController();
  final _thresholdController = TextEditingController(text: '80');

  String _categorySelection = _allCategories;
  BudgetPeriodType _periodType = BudgetPeriodType.monthly;
  DateTime _referenceDate = DateTime.now();
  DateTime _customStartAt = DateTime.now();
  DateTime _customEndAt = DateTime.now();

  bool get _isEditing => widget.budget != null;

  @override
  void initState() {
    super.initState();

    final existing = widget.budget;

    if (existing != null) {
      _nameController.text = existing.name;
      _limitController.text = existing.limit.majorUnits.toStringAsFixed(2);
      _thresholdController.text = existing.alertThresholdPercentage.toString();
      _categorySelection = existing.categoryId ?? _allCategories;
      _periodType = existing.periodType;
      _referenceDate = existing.startAt;
      _customStartAt = existing.startAt;
      _customEndAt = existing.endAt;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _limitController.dispose();
    _thresholdController.dispose();
    super.dispose();
  }

  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');

    return '$day/$month/${date.year}';
  }

  BudgetPeriod get _selectedPeriod {
    return BudgetPeriodCalculator.calculate(
      periodType: _periodType,
      referenceDate: _referenceDate,
      customStartAt: _customStartAt,
      customEndAt: _customEndAt,
    );
  }

  String get _periodPreview {
    final period = _selectedPeriod;

    return '${_formatDate(period.startAt)} - ${_formatDate(period.endAt)}';
  }

  Future<void> _selectReferenceDate() async {
    final selectedDate = await showDatePicker(
      context: context,
      initialDate: _referenceDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(DateTime.now().year + 20),
    );

    if (selectedDate != null) {
      setState(() {
        _referenceDate = selectedDate;
      });
    }
  }

  Future<void> _selectCustomStartDate() async {
    final selectedDate = await showDatePicker(
      context: context,
      initialDate: _customStartAt,
      firstDate: DateTime(2020),
      lastDate: DateTime(DateTime.now().year + 20),
    );

    if (selectedDate != null) {
      setState(() {
        _customStartAt = selectedDate;

        if (_customEndAt.isBefore(selectedDate)) {
          _customEndAt = selectedDate;
        }
      });
    }
  }

  Future<void> _selectCustomEndDate() async {
    final selectedDate = await showDatePicker(
      context: context,
      initialDate: _customEndAt.isBefore(_customStartAt)
          ? _customStartAt
          : _customEndAt,
      firstDate: _customStartAt,
      lastDate: DateTime(DateTime.now().year + 20),
    );

    if (selectedDate != null) {
      setState(() {
        _customEndAt = selectedDate;
      });
    }
  }

  String? _validateName(String? value) {
    final name = value?.trim() ?? '';

    if (name.isEmpty) {
      return 'Enter a budget name.';
    }

    if (name.length > 100) {
      return 'The name cannot exceed 100 characters.';
    }

    return null;
  }

  String? _validateLimit(String? value) {
    final limitMinor = MoneyInputParser.parseToMinorUnits(value ?? '');

    if (limitMinor == null) {
      return 'Enter a valid amount with up to two decimal places.';
    }

    if (limitMinor <= 0) {
      return 'The budget limit must be greater than zero.';
    }

    if (limitMinor > MoneyLimits.maximumMinorUnits) {
      return 'The budget limit cannot exceed ${MoneyLimits.maximumFormatted}.';
    }

    return null;
  }

  String? _validateThreshold(String? value) {
    final threshold = int.tryParse(value ?? '');

    if (threshold == null || threshold < 1 || threshold > 100) {
      return 'Enter a percentage from 1 to 100.';
    }

    return null;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final limitMinor = MoneyInputParser.parseToMinorUnits(
      _limitController.text,
    );
    final threshold = int.tryParse(_thresholdController.text);

    if (limitMinor == null || threshold == null) {
      return;
    }

    final categoryId = _categorySelection == _allCategories
        ? null
        : _categorySelection;
    final existing = widget.budget;

    final succeeded = existing == null
        ? await ref
              .read(budgetControllerProvider.notifier)
              .createBudget(
                name: _nameController.text,
                categoryId: categoryId,
                limitMinor: limitMinor,
                periodType: _periodType,
                referenceDate: _referenceDate,
                customStartAt: _customStartAt,
                customEndAt: _customEndAt,
                alertThresholdPercentage: threshold,
              )
        : await ref
              .read(budgetControllerProvider.notifier)
              .updateBudget(
                originalBudget: existing,
                name: _nameController.text,
                categoryId: categoryId,
                limitMinor: limitMinor,
                periodType: _periodType,
                referenceDate: _referenceDate,
                customStartAt: _customStartAt,
                customEndAt: _customEndAt,
                alertThresholdPercentage: threshold,
              );

    if (!mounted) {
      return;
    }

    if (succeeded) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isEditing
                ? 'Budget updated successfully.'
                : 'Budget created successfully.',
          ),
        ),
      );

      Navigator.of(context).pop(_isEditing);
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Unable to save the budget. Please try again.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controllerState = ref.watch(budgetControllerProvider);
    final isSaving = controllerState.isLoading;

    return AppPageScaffold(
      title: _isEditing ? 'Edit budget' : 'Add budget',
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
                      controller: _nameController,
                      enabled: !isSaving,
                      maxLength: 100,
                      style: const TextStyle(
                        fontFamily: 'Farsan',
                        color: AppColours.ink,
                        fontSize: 18,
                        letterSpacing: 0.5,
                      ),
                      decoration: AppStyles.formFieldDecoration(
                        labelText: 'Budget name',
                      ),
                      validator: _validateName,
                    ),
                  ),
                  const SizedBox(height: 11),
                  AppFormFieldShadow(
                    child: DropdownButtonFormField<String>(
                      initialValue: _categorySelection,
                      isExpanded: true,
                      menuMaxHeight: 220,
                      style: const TextStyle(
                        fontFamily: 'Farsan',
                        color: AppColours.ink,
                        fontSize: 18,
                        letterSpacing: 0.5,
                      ),
                      decoration: AppStyles.formFieldDecoration(
                        labelText: 'Spending category',
                      ),
                      items: [
                        const DropdownMenuItem(
                          value: _allCategories,
                          child: Text(
                            'All expense categories',
                            style: TextStyle(
                              fontFamily: 'Farsan',
                              fontSize: 18,
                            ),
                          ),
                        ),
                        ...PredefinedTransactionCategories.expenses.map(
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
                        ),
                      ],
                      onChanged: isSaving
                          ? null
                          : (value) {
                              if (value != null) {
                                setState(() {
                                  _categorySelection = value;
                                });
                              }
                            },
                    ),
                  ),
                  const SizedBox(height: 26),
                  AppFormFieldShadow(
                    child: TextFormField(
                      controller: _limitController,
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
                        labelText: 'Budget limit',
                        prefixText: 'RM ',
                      ),
                      validator: _validateLimit,
                    ),
                  ),
                  const SizedBox(height: 26),
                  AppFormFieldShadow(
                    child: DropdownButtonFormField<BudgetPeriodType>(
                      initialValue: _periodType,
                      isExpanded: true,
                      style: const TextStyle(
                        fontFamily: 'Farsan',
                        color: AppColours.ink,
                        fontSize: 18,
                        letterSpacing: 0.5,
                      ),
                      decoration: AppStyles.formFieldDecoration(
                        labelText: 'Budget period',
                      ),
                      items: BudgetPeriodType.values
                          .map(
                            (type) => DropdownMenuItem(
                              value: type,
                              child: Text(
                                type.label,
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
                          : (type) {
                              if (type != null) {
                                setState(() {
                                  _periodType = type;
                                });
                              }
                            },
                    ),
                  ),
                  const SizedBox(height: 26),
                  if (_periodType == BudgetPeriodType.custom) ...[
                    AppDateFormField(
                      title: 'Start date',
                      value: _formatDate(_customStartAt),
                      onTap: isSaving ? null : _selectCustomStartDate,
                    ),
                    const SizedBox(height: 26),
                    AppDateFormField(
                      title: 'End date',
                      value: _formatDate(_customEndAt),
                      onTap: isSaving ? null : _selectCustomEndDate,
                    ),
                  ] else
                    AppDateFormField(
                      title: _periodType == BudgetPeriodType.monthly
                          ? 'Select budget month'
                          : 'Select a date within the budget week',
                      value: _formatDate(_referenceDate),
                      onTap: isSaving ? null : _selectReferenceDate,
                    ),
                  const SizedBox(height: 5),
                  Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: Text(
                      'Budget period: $_periodPreview',
                      style: const TextStyle(
                        fontFamily: 'Farsan',
                        color: AppColours.deleteRed,
                        fontSize: 16,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  AppFormFieldShadow(
                    child: TextFormField(
                      controller: _thresholdController,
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
                        labelText: 'Alert threshold',
                        suffixText: '%',
                      ),
                      validator: _validateThreshold,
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
                          ? 'Update budget'
                          : 'Save budget',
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
