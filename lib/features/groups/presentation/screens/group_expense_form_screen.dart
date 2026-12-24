// This screen collects group expense details, participants and split settings.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router.dart';
import '../../../../app/app_colours.dart';
import '../../../../app/app_styles.dart';
import '../../../../core/domain/constants/money_limits.dart';
import '../../../../core/domain/value_objects/money.dart';
import '../../../../core/presentation/formatters/money_input_parser.dart';
import '../../../../core/presentation/widgets/app_date_form_field.dart';
import '../../../../core/presentation/widgets/app_form_field_shadow.dart';
import '../../../../core/presentation/widgets/app_page_scaffold.dart';
import '../../../../core/presentation/widgets/receipt_form_panel.dart';
import '../../../../core/presentation/widgets/responsive_amount_text.dart';
import '../../application/group_expense_controller.dart';
import '../../application/group_providers.dart';
import '../../domain/entities/expense_group.dart';
import '../../domain/entities/group_enums.dart';
import '../../domain/entities/group_member.dart';
import '../../domain/entities/group_guest.dart';
import '../../domain/entities/group_expense.dart';
import '../../domain/entities/group_expense_allocation.dart';
import '../../domain/entities/group_expense_item.dart';
import '../../../personal_transactions/domain/entities/personal_transaction_enums.dart';
import '../../../personal_transactions/presentation/extensions/personal_transaction_display_extensions.dart';
import '../../../personal_transactions/domain/entities/transaction_category.dart';
import '../../../receipt_processing/application/receipt_extraction_controller.dart';
import '../../../receipt_processing/application/receipt_processing_controller.dart';
import '../../../receipt_processing/domain/entities/receipt_draft.dart';
import '../../../receipt_processing/domain/entities/receipt_line_item.dart';
import '../../../receipt_processing/presentation/widgets/receipt_breakdown_card.dart';

class GroupExpenseFormArguments {
  const GroupExpenseFormArguments({
    required this.group,
    required this.expense,
    required this.items,
    required this.allocations,
  });

  final ExpenseGroup group;
  final GroupExpense expense;
  final List<GroupExpenseItem> items;
  final List<GroupExpenseAllocation> allocations;
}

class GroupExpenseFormScreen extends ConsumerStatefulWidget {
  const GroupExpenseFormScreen({
    required this.group,
    this.existingExpense,
    this.initialItems = const <GroupExpenseItem>[],
    this.initialAllocations = const <GroupExpenseAllocation>[],
    super.key,
  });

  final ExpenseGroup group;
  final GroupExpense? existingExpense;
  final List<GroupExpenseItem> initialItems;
  final List<GroupExpenseAllocation> initialAllocations;

  @override
  ConsumerState<GroupExpenseFormScreen> createState() {
    return _GroupExpenseFormScreenState();
  }
}

class _GroupExpenseFormScreenState
    extends ConsumerState<GroupExpenseFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _subtotalController = TextEditingController();
  final _discountController = TextEditingController();
  final _taxController = TextEditingController();
  final _serviceChargeController = TextEditingController();
  final _noteController = TextEditingController();

  final Set<String> _selectedParticipantIds = {};
  final Map<String, TextEditingController> _unequalShareControllers = {};
  final Map<int, Set<String>> _lineItemParticipantIds = {};

  GroupExpenseSplitMethod _splitMethod = GroupExpenseSplitMethod.equal;
  String? _payerId;
  String _categoryId = 'expense_other';
  PaymentMethod _paymentMethod = PaymentMethod.cash;
  String? _participantError;
  DateTime _occurredAt = DateTime.now();
  ReceiptDraft? _receiptDraft;
  bool _isReceiptAssisted = false;
  bool get _isEditing {
    return widget.existingExpense != null;
  }

  @override
  void initState() {
    super.initState();

    final expense = widget.existingExpense;

    if (expense == null) {
      return;
    }

    _titleController.text = expense.title;
    _subtotalController.text = _formatInputAmount(expense.subtotalMinor);
    _discountController.text = _formatInputAmount(expense.discountMinor);
    _taxController.text = _formatInputAmount(expense.taxMinor);
    _serviceChargeController.text = _formatInputAmount(
      expense.serviceChargeMinor,
    );
    _noteController.text = expense.note ?? '';

    _payerId = expense.payerId;
    _categoryId = expense.categoryId;
    _paymentMethod = expense.paymentMethod;
    _occurredAt = expense.occurredAt;
    _splitMethod = expense.splitMethod;

    _selectedParticipantIds.addAll(expense.participantIds);

    final allocationsByParticipant = {
      for (final allocation in widget.initialAllocations)
        allocation.userId: allocation,
    };

    for (final participantId in expense.participantIds) {
      final allocation = allocationsByParticipant[participantId];

      _unequalShareControllers[participantId] = TextEditingController(
        text: allocation == null
            ? ''
            : _formatInputAmount(allocation.itemSubtotalMinor),
      );
    }

    if (widget.initialItems.isEmpty) {
      return;
    }

    final lineItems = widget.initialItems
        .map(
          (item) => ReceiptLineItem(
            name: item.name,
            quantity: item.quantity,
            unitAmountMinor: item.unitAmountMinor,
            subtotalMinor: item.subtotalMinor,
            categoryId: item.categoryId,
            aiSuggested: item.aiSuggested,
          ),
        )
        .toList(growable: false);

    _receiptDraft = ReceiptDraft(
      merchantName: expense.title,
      transactionDate: expense.occurredAt,
      lineItems: lineItems,
      subtotalMinor: expense.subtotalMinor,
      discountMinor: expense.discountMinor,
      taxMinor: expense.taxMinor,
      serviceChargeMinor: expense.serviceChargeMinor,
      totalMinor: expense.totalMinor,
      currency: expense.currency,
      categoryId: expense.categoryId,
      aiAssisted: expense.aiAssisted,
    );

    _isReceiptAssisted = false;

    for (var index = 0; index < widget.initialItems.length; index++) {
      _lineItemParticipantIds[index] = widget.initialItems[index].participantIds
          .toSet();
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _subtotalController.dispose();
    _discountController.dispose();
    _taxController.dispose();
    _serviceChargeController.dispose();
    _noteController.dispose();

    for (final controller in _unequalShareControllers.values) {
      controller.dispose();
    }

    super.dispose();
  }

  int _parseAmount(String value) {
    return MoneyInputParser.parseToMinorUnits(value) ?? 0;
  }

  int get _subtotalMinor {
    return _parseAmount(_subtotalController.text);
  }

  int get _taxMinor {
    return _parseAmount(_taxController.text);
  }

  int get _discountMinor {
    return _parseAmount(_discountController.text);
  }

  int get _serviceChargeMinor {
    return _parseAmount(_serviceChargeController.text);
  }

  int get _totalMinor {
    return _subtotalMinor - _discountMinor + _taxMinor + _serviceChargeMinor;
  }

  String get _formattedTotal {
    return Money(
      minorUnits: _totalMinor,
      currency: widget.group.defaultCurrency,
    ).formatted;
  }

  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');

    return '$day/$month/${date.year}';
  }

  String? _validateTitle(String? value) {
    final title = value?.trim() ?? '';

    if (title.isEmpty) {
      return 'Enter an expense title.';
    }

    if (title.length > 100) {
      return 'The title cannot exceed 100 characters.';
    }

    return null;
  }

  String? _validateSubtotal(String? value) {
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

  String? _validateOptionalAmount(String? value) {
    final input = value?.trim() ?? '';

    if (input.isEmpty) {
      return null;
    }

    final amountMinor = MoneyInputParser.parseToMinorUnits(input);

    if (amountMinor == null) {
      return 'Enter a valid amount with up to two decimal places.';
    }

    if (amountMinor < 0) {
      return 'The amount cannot be negative.';
    }

    if (amountMinor > MoneyLimits.maximumMinorUnits) {
      return 'The amount cannot exceed ${MoneyLimits.maximumFormatted}.';
    }

    return null;
  }

  String? _validateDiscount(String? value) {
    final validationMessage = _validateOptionalAmount(value);

    if (validationMessage != null) {
      return validationMessage;
    }

    final discountMinor = MoneyInputParser.parseToMinorUnits(value ?? '') ?? 0;

    if (discountMinor > _subtotalMinor) {
      return 'The discount cannot exceed the expense amount.';
    }

    return null;
  }

  String? _validateUnequalShare(String? value) {
    if (_splitMethod != GroupExpenseSplitMethod.unequal) {
      return null;
    }

    final amountMinor = MoneyInputParser.parseToMinorUnits(value ?? '');

    if (amountMinor == null) {
      return 'Enter a valid share amount.';
    }

    if (amountMinor <= 0) {
      return 'The share must be greater than zero.';
    }

    return null;
  }

  String? _validatePayer(String? value) {
    if (value == null || value.isEmpty) {
      return 'Select the member who paid.';
    }

    return null;
  }

  Future<void> _selectDate() async {
    final selectedDate = await showDatePicker(
      context: context,
      initialDate: _occurredAt,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );

    if (selectedDate == null) {
      return;
    }

    setState(() {
      _occurredAt = selectedDate;
    });
  }

  void _toggleParticipant(String participantId, bool selected) {
    setState(() {
      if (selected) {
        _selectedParticipantIds.add(participantId);
        _unequalShareControllers.putIfAbsent(
          participantId,
          TextEditingController.new,
        );
      } else {
        _selectedParticipantIds.remove(participantId);
        _unequalShareControllers.remove(participantId)?.dispose();

        for (final assignedParticipantIds in _lineItemParticipantIds.values) {
          assignedParticipantIds.remove(participantId);
        }
      }

      if (_selectedParticipantIds.isNotEmpty) {
        _participantError = null;
      }
    });
  }

  void _toggleLineItemParticipant(
    int itemIndex,
    String participantId,
    bool selected,
  ) {
    setState(() {
      final assignedParticipantIds = _lineItemParticipantIds.putIfAbsent(
        itemIndex,
        () => <String>{},
      );

      if (selected) {
        assignedParticipantIds.add(participantId);
      } else {
        assignedParticipantIds.remove(participantId);
      }
    });
  }

  String _formatInputAmount(int amountMinor) {
    return (amountMinor / 100).toStringAsFixed(2);
  }

  void _applyItemDraft(ReceiptDraft draft, {required bool receiptAssisted}) {
    final merchantName = draft.merchantName.trim();

    setState(() {
      _receiptDraft = draft;
      _isReceiptAssisted = receiptAssisted;
      _categoryId = draft.categoryId;
      _lineItemParticipantIds.clear();

      for (var index = 0; index < draft.lineItems.length; index++) {
        _lineItemParticipantIds[index] = <String>{};
      }

      _subtotalController.text = _formatInputAmount(draft.subtotalMinor);
      _discountController.text = _formatInputAmount(draft.discountMinor);
      _taxController.text = _formatInputAmount(draft.taxMinor);
      _serviceChargeController.text = _formatInputAmount(
        draft.serviceChargeMinor,
      );
      _occurredAt = draft.transactionDate ?? _occurredAt;

      if (_titleController.text.trim().isEmpty && merchantName.isNotEmpty) {
        _titleController.text = merchantName.length <= 100
            ? merchantName
            : merchantName.substring(0, 100);
      }
    });
  }

  bool _validateReceiptCurrency(ReceiptDraft draft) {
    if (draft.currency == widget.group.defaultCurrency) {
      return true;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'The item currency must be ${widget.group.defaultCurrency}.',
          style: const TextStyle(fontFamily: 'Farsan', fontSize: 18),
        ),
      ),
    );

    return false;
  }

  Future<void> _openReceiptScanner() async {
    ref.read(receiptProcessingControllerProvider.notifier).clearImage();
    ref.read(receiptExtractionControllerProvider.notifier).clearDraft();

    final receipt = await context.push<ReceiptDraft>(AppRoutes.scanReceipt);

    if (receipt == null || !mounted || !_validateReceiptCurrency(receipt)) {
      return;
    }

    _applyItemDraft(receipt, receiptAssisted: true);

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'The confirmed receipt was added to the group expense.',
          style: TextStyle(fontFamily: 'Farsan', fontSize: 18),
        ),
      ),
    );
  }

  Future<void> _openManualItemEntry() async {
    final draft = ReceiptDraft(
      merchantName: _titleController.text.trim(),
      transactionDate: _occurredAt,
      lineItems: const [],
      subtotalMinor: 0,
      taxMinor: 0,
      serviceChargeMinor: 0,
      totalMinor: 0,
      currency: widget.group.defaultCurrency,
      categoryId: _categoryId,
      aiAssisted: false,
    );

    final completedDraft = await context.push<ReceiptDraft>(
      AppRoutes.reviewReceipt,
      extra: draft,
    );

    if (completedDraft == null ||
        !mounted ||
        !_validateReceiptCurrency(completedDraft)) {
      return;
    }

    _applyItemDraft(completedDraft, receiptAssisted: false);

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'The item details were added to the group expense.',
          style: TextStyle(fontFamily: 'Farsan', fontSize: 18),
        ),
      ),
    );
  }

  Future<void> _editReceipt() async {
    final draft = _receiptDraft;

    if (draft == null) {
      return;
    }

    final updatedDraft = await context.push<ReceiptDraft>(
      AppRoutes.reviewReceipt,
      extra: draft,
    );

    if (updatedDraft == null ||
        !mounted ||
        !_validateReceiptCurrency(updatedDraft)) {
      return;
    }

    _applyItemDraft(updatedDraft, receiptAssisted: _isReceiptAssisted);
  }

  void _removeReceipt() {
    setState(() {
      _receiptDraft = null;
      _isReceiptAssisted = false;
      _lineItemParticipantIds.clear();

      if (_splitMethod == GroupExpenseSplitMethod.lineItem) {
        _splitMethod = GroupExpenseSplitMethod.equal;
      }
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'The item details were removed. '
          'You can continue with the entered totals.',
          style: TextStyle(fontFamily: 'Farsan', fontSize: 18),
        ),
      ),
    );
  }

  void _showReceiptAmountEditingMessage() {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text(
            'Edit this amount from the item details above.',
            style: TextStyle(fontFamily: 'Farsan', fontSize: 18),
          ),
        ),
      );
  }

  Future<void> _save() async {
    final formIsValid = _formKey.currentState?.validate() ?? false;
    final participantsAreValid = _selectedParticipantIds.isNotEmpty;

    if (!participantsAreValid) {
      setState(() {
        _participantError = 'Select at least one participant.';
      });
    }

    if (!formIsValid || !participantsAreValid) {
      return;
    }

    final unequalSubtotalShares = <String, int>{
      for (final participantId in _selectedParticipantIds)
        participantId: _parseAmount(
          _unequalShareControllers[participantId]?.text ?? '',
        ),
    };

    if (_splitMethod == GroupExpenseSplitMethod.unequal) {
      final enteredShareTotal = unequalSubtotalShares.values.fold<int>(
        0,
        (total, share) => total + share,
      );

      if (enteredShareTotal != _subtotalMinor) {
        final formattedSubtotal = Money(
          minorUnits: _subtotalMinor,
          currency: widget.group.defaultCurrency,
        ).formatted;

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'The participant shares must add up to $formattedSubtotal.',
              style: const TextStyle(fontFamily: 'Farsan', fontSize: 18),
            ),
          ),
        );

        return;
      }
    }

    if (_totalMinor <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'The total must be greater than zero.',
            style: TextStyle(fontFamily: 'Farsan', fontSize: 18),
          ),
        ),
      );

      return;
    }

    if (_totalMinor > MoneyLimits.maximumMinorUnits) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'The total cannot exceed ${MoneyLimits.maximumFormatted}.',
            style: const TextStyle(fontFamily: 'Farsan', fontSize: 18),
          ),
        ),
      );

      return;
    }

    final receipt = _receiptDraft;
    final lineItemParticipantIds = <int, List<String>>{};

    if (_splitMethod == GroupExpenseSplitMethod.lineItem) {
      if (receipt == null || receipt.lineItems.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Add item details before using line item splitting.',
              style: TextStyle(fontFamily: 'Farsan', fontSize: 18),
            ),
          ),
        );

        return;
      }

      for (var index = 0; index < receipt.lineItems.length; index++) {
        final assignedParticipantIds =
            _lineItemParticipantIds[index] ?? const <String>{};

        if (assignedParticipantIds.isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Assign at least one participant to every item.',
                style: TextStyle(fontFamily: 'Farsan', fontSize: 18),
              ),
            ),
          );

          return;
        }

        lineItemParticipantIds[index] = assignedParticipantIds.toList(
          growable: false,
        );
      }

      final assignedParticipantIds = lineItemParticipantIds.values
          .expand((participantIds) => participantIds)
          .toSet();

      if (!assignedParticipantIds.containsAll(_selectedParticipantIds)) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Every selected participant must be assigned to an item.',
              style: TextStyle(fontFamily: 'Farsan', fontSize: 18),
            ),
          ),
        );

        return;
      }
    }

    if (receipt != null &&
        (receipt.subtotalMinor != _subtotalMinor ||
            receipt.discountMinor != _discountMinor ||
            receipt.taxMinor != _taxMinor ||
            receipt.serviceChargeMinor != _serviceChargeMinor)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'The amounts must match the confirmed receipt. '
            'Edit the receipt to change them.',
            style: TextStyle(fontFamily: 'Farsan', fontSize: 18),
          ),
        ),
      );

      return;
    }

    final payerId = _payerId;

    if (payerId == null) {
      return;
    }

    final controller = ref.read(groupExpenseControllerProvider.notifier);

    final lineItems = receipt?.lineItems ?? const <ReceiptLineItem>[];

    final succeeded = _isEditing
        ? await controller.updateExpense(
            existingExpense: widget.existingExpense!,
            title: _titleController.text,
            categoryId: _categoryId,
            participantIds: _selectedParticipantIds.toList(),
            splitMethod: _splitMethod,
            unequalSubtotalShares:
                _splitMethod == GroupExpenseSplitMethod.unequal
                ? unequalSubtotalShares
                : const <String, int>{},
            lineItemParticipantIds:
                _splitMethod == GroupExpenseSplitMethod.lineItem
                ? lineItemParticipantIds
                : const <int, List<String>>{},
            subtotalMinor: _subtotalMinor,
            discountMinor: _discountMinor,
            taxMinor: _taxMinor,
            serviceChargeMinor: _serviceChargeMinor,
            paymentMethod: _paymentMethod,
            occurredAt: _occurredAt,
            lineItems: lineItems,
            aiAssisted: receipt?.aiAssisted ?? false,
            note: _noteController.text,
          )
        : await controller.createExpense(
            groupId: widget.group.id,
            title: _titleController.text,
            categoryId: _categoryId,
            payerId: payerId,
            participantIds: _selectedParticipantIds.toList(),
            splitMethod: _splitMethod,
            unequalSubtotalShares:
                _splitMethod == GroupExpenseSplitMethod.unequal
                ? unequalSubtotalShares
                : const <String, int>{},
            lineItemParticipantIds:
                _splitMethod == GroupExpenseSplitMethod.lineItem
                ? lineItemParticipantIds
                : const <int, List<String>>{},
            subtotalMinor: _subtotalMinor,
            discountMinor: _discountMinor,
            taxMinor: _taxMinor,
            serviceChargeMinor: _serviceChargeMinor,
            currency: widget.group.defaultCurrency,
            paymentMethod: _paymentMethod,
            occurredAt: _occurredAt,
            lineItems: lineItems,
            aiAssisted: receipt?.aiAssisted ?? false,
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
                ? 'Group expense updated successfully.'
                : 'Group expense saved successfully.',
            style: const TextStyle(fontFamily: 'Farsan', fontSize: 18),
          ),
        ),
      );

      Navigator.of(context).pop(true);
      return;
    }

    final controllerState = ref.read(groupExpenseControllerProvider);

    controllerState.whenOrNull(
      error: (error, stackTrace) {
        debugPrint(
          '${_isEditing ? 'Update' : 'Create'} group expense error: $error',
        );
        debugPrintStack(stackTrace: stackTrace);
      },
    );

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          _isEditing
              ? 'Unable to update the group expense. Please try again.'
              : 'Unable to save the group expense. Please try again.',
          style: const TextStyle(fontFamily: 'Farsan', fontSize: 18),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final membersValue = ref.watch(groupMembersProvider(widget.group.id));
    final guestsValue = ref.watch(groupGuestsProvider(widget.group.id));
    final controllerState = ref.watch(groupExpenseControllerProvider);
    final isSaving = controllerState.isLoading;

    final activeMembers =
        membersValue.value
            ?.where((member) => member.status == GroupMemberStatus.active)
            .toList() ??
        const <GroupMember>[];

    final activeGuests =
        guestsValue.value?.where((guest) => guest.active).toList() ??
        const <GroupGuest>[];

    final canSave =
        !isSaving &&
        !membersValue.isLoading &&
        !membersValue.hasError &&
        !guestsValue.isLoading &&
        !guestsValue.hasError;

    return AppPageScaffold(
      title: _isEditing ? 'Edit group expense' : 'Add group expense',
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
                    padding: EdgeInsets.only(left: 4),
                    child: Text(
                      '1. Receipt details (optional)',
                      style: TextStyle(
                        fontFamily: 'Farsan',
                        color: AppColours.ink,
                        fontSize: 23,
                        height: 1,
                        letterSpacing: 0.6,
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  if (_receiptDraft == null) ...[
                    OutlinedButton.icon(
                      onPressed: isSaving ? null : _openReceiptScanner,
                      style: AppStyles.successActionButton,
                      icon: const Icon(
                        Icons.document_scanner_outlined,
                        size: 17,
                      ),
                      label: const Text('Scan receipt'),
                    ),
                    const SizedBox(height: 13),
                    FilledButton.icon(
                      onPressed: isSaving ? null : _openManualItemEntry,
                      style: AppStyles.primaryActionButton,
                      icon: const Icon(Icons.format_list_bulleted, size: 17),
                      label: const Text('Enter receipt items manually'),
                    ),
                    const SizedBox(height: 30),
                  ] else ...[
                    ReceiptBreakdownCard(
                      title: _isReceiptAssisted
                          ? 'Group receipt breakdown'
                          : 'Group item breakdown',
                      merchantName: _receiptDraft!.merchantName,
                      items: _receiptDraft!.lineItems
                          .map(
                            (item) => ReceiptBreakdownItem(
                              name: item.name,
                              quantity: item.quantity,
                              unitAmountMinor: item.unitAmountMinor,
                              subtotalMinor: item.subtotalMinor,
                              categoryName:
                                  PredefinedTransactionCategories.nameFor(
                                    item.categoryId,
                                  ),
                            ),
                          )
                          .toList(growable: false),
                      subtotalMinor: _receiptDraft!.subtotalMinor,
                      discountMinor: _receiptDraft!.discountMinor,
                      taxMinor: _receiptDraft!.taxMinor,
                      serviceChargeMinor: _receiptDraft!.serviceChargeMinor,
                      onEdit: isSaving ? null : _editReceipt,
                    ),
                    const SizedBox(height: 13),
                    OutlinedButton.icon(
                      onPressed: isSaving ? null : _removeReceipt,
                      style: AppStyles.neutralActionButton,
                      icon: const Icon(Icons.close, size: 17),
                      label: const Text('Remove item details'),
                    ),
                    const SizedBox(height: 30),
                  ],
                  const Padding(
                    padding: EdgeInsets.only(left: 4),
                    child: Text(
                      '2. Expense information',
                      style: TextStyle(
                        fontFamily: 'Farsan',
                        color: AppColours.ink,
                        fontSize: 23,
                        height: 1,
                        letterSpacing: 0.6,
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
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
                        labelText: 'Expense title',
                      ),
                      validator: _validateTitle,
                    ),
                  ),
                  const SizedBox(height: 11),
                  AppDateFormField(
                    title: 'Expense date',
                    value: _formatDate(_occurredAt),
                    onTap: isSaving ? null : _selectDate,
                  ),
                  const SizedBox(height: 26),
                  AppFormFieldShadow(
                    child: DropdownButtonFormField<String>(
                      key: ValueKey(_categoryId),
                      initialValue: _categoryId,
                      isExpanded: true,
                      menuMaxHeight: 300,
                      style: const TextStyle(
                        fontFamily: 'Farsan',
                        color: AppColours.ink,
                        fontSize: 18,
                        letterSpacing: 0.5,
                      ),
                      decoration: AppStyles.formFieldDecoration(
                        labelText: 'Category',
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
                  ),
                  const SizedBox(height: 26),
                  AppFormFieldShadow(
                    child: TextFormField(
                      controller: _subtotalController,
                      enabled: !isSaving,
                      readOnly: _receiptDraft != null,
                      onTap: _receiptDraft != null
                          ? _showReceiptAmountEditingMessage
                          : null,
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
                        labelText: 'Expense amount',
                        prefixText: '${widget.group.defaultCurrency} ',
                      ),
                      validator: _validateSubtotal,
                      onChanged: (_) {
                        setState(() {});
                      },
                    ),
                  ),
                  const SizedBox(height: 26),
                  AppFormFieldShadow(
                    child: TextFormField(
                      controller: _discountController,
                      enabled: !isSaving,
                      readOnly: _receiptDraft != null,
                      onTap: _receiptDraft != null
                          ? _showReceiptAmountEditingMessage
                          : null,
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
                        labelText: 'Discount',
                        prefixText: '${widget.group.defaultCurrency} ',
                      ),
                      validator: _validateDiscount,
                      onChanged: (_) {
                        setState(() {});
                      },
                    ),
                  ),
                  const SizedBox(height: 26),
                  AppFormFieldShadow(
                    child: TextFormField(
                      controller: _taxController,
                      enabled: !isSaving,
                      readOnly: _receiptDraft != null,
                      onTap: _receiptDraft != null
                          ? _showReceiptAmountEditingMessage
                          : null,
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
                        labelText: 'Tax',
                        prefixText: '${widget.group.defaultCurrency} ',
                      ),
                      validator: _validateOptionalAmount,
                      onChanged: (_) {
                        setState(() {});
                      },
                    ),
                  ),
                  const SizedBox(height: 26),
                  AppFormFieldShadow(
                    child: TextFormField(
                      controller: _serviceChargeController,
                      enabled: !isSaving,
                      readOnly: _receiptDraft != null,
                      onTap: _receiptDraft != null
                          ? _showReceiptAmountEditingMessage
                          : null,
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
                        labelText: 'Service charge',
                        prefixText: '${widget.group.defaultCurrency} ',
                      ),
                      validator: _validateOptionalAmount,
                      onChanged: (_) {
                        setState(() {});
                      },
                    ),
                  ),
                  const SizedBox(height: 26),
                  _TotalPreviewCard(
                    formattedTotal: _formattedTotal,
                    participantCount: _selectedParticipantIds.length,
                  ),
                  const SizedBox(height: 35),
                  const Padding(
                    padding: EdgeInsets.only(left: 4),
                    child: Text(
                      '3. Split expense',
                      style: TextStyle(
                        fontFamily: 'Farsan',
                        color: AppColours.ink,
                        fontSize: 23,
                        height: 1,
                        letterSpacing: 0.6,
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  AppFormFieldShadow(
                    child: DropdownButtonFormField<String>(
                      initialValue: _payerId,
                      isExpanded: true,
                      menuMaxHeight: 250,
                      decoration: AppStyles.formFieldDecoration(
                        labelText: 'Paid by',
                      ),
                      style: const TextStyle(
                        fontFamily: 'Farsan',
                        color: AppColours.ink,
                        fontSize: 18,
                        letterSpacing: 0.5,
                      ),
                      items: activeMembers
                          .map(
                            (member) => DropdownMenuItem(
                              value: member.userId,
                              child: Text(
                                member.displayNameSnapshot,
                                softWrap: true,
                                style: const TextStyle(
                                  fontFamily: 'Farsan',
                                  fontSize: 18,
                                ),
                              ),
                            ),
                          )
                          .toList(),
                      validator: _validatePayer,
                      onChanged: isSaving || _isEditing
                          ? null
                          : (value) {
                              setState(() {
                                _payerId = value;
                              });
                            },
                    ),
                  ),
                  const SizedBox(height: 26),
                  AppFormFieldShadow(
                    child: DropdownButtonFormField<PaymentMethod>(
                      initialValue: _paymentMethod,
                      isExpanded: true,
                      menuMaxHeight: 300,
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
                  ),
                  const SizedBox(height: 26),
                  AppFormFieldShadow(
                    child: DropdownButtonFormField<GroupExpenseSplitMethod>(
                      initialValue: _splitMethod,
                      isExpanded: true,
                      decoration: AppStyles.formFieldDecoration(
                        labelText: 'Split method',
                      ),
                      style: const TextStyle(
                        fontFamily: 'Farsan',
                        color: AppColours.ink,
                        fontSize: 18,
                        letterSpacing: 0.5,
                      ),
                      items: [
                        const DropdownMenuItem(
                          value: GroupExpenseSplitMethod.equal,
                          child: Text('Equal split'),
                        ),
                        const DropdownMenuItem(
                          value: GroupExpenseSplitMethod.unequal,
                          child: Text('Unequal split'),
                        ),
                        if (_receiptDraft?.lineItems.isNotEmpty ?? false)
                          const DropdownMenuItem(
                            value: GroupExpenseSplitMethod.lineItem,
                            child: Text('Line item split'),
                          ),
                      ],
                      onChanged: isSaving
                          ? null
                          : (method) {
                              if (method == null) {
                                return;
                              }

                              setState(() {
                                _splitMethod = method;
                                _participantError = null;
                              });
                            },
                    ),
                  ),
                  const SizedBox(height: 26),
                  _ParticipantSelectionCard(
                    members: activeMembers,
                    guests: activeGuests,
                    selectedParticipantIds: _selectedParticipantIds,
                    errorText: _participantError,
                    enabled: !isSaving,
                    onChanged: _toggleParticipant,
                  ),
                  if (_splitMethod == GroupExpenseSplitMethod.lineItem &&
                      _receiptDraft != null) ...[
                    const SizedBox(height: 26),
                    _LineItemAssignmentsCard(
                      items: _receiptDraft!.lineItems,
                      members: activeMembers,
                      guests: activeGuests,
                      selectedParticipantIds: _selectedParticipantIds,
                      assignments: _lineItemParticipantIds,
                      currency: widget.group.defaultCurrency,
                      enabled: !isSaving,
                      onChanged: _toggleLineItemParticipant,
                    ),
                  ],
                  if (_splitMethod == GroupExpenseSplitMethod.unequal &&
                      _selectedParticipantIds.isNotEmpty) ...[
                    const SizedBox(height: 26),
                    _UnequalSharesCard(
                      members: activeMembers,
                      guests: activeGuests,
                      selectedParticipantIds: _selectedParticipantIds,
                      controllers: _unequalShareControllers,
                      subtotalMinor: _subtotalMinor,
                      currency: widget.group.defaultCurrency,
                      enabled: !isSaving,
                      validator: _validateUnequalShare,
                      onSharesChanged: () {
                        setState(() {});
                      },
                    ),
                  ],
                  if (membersValue.isLoading || guestsValue.isLoading) ...[
                    const SizedBox(height: 14),
                    const Center(
                      child: CircularProgressIndicator(
                        color: AppColours.signInYellow,
                        strokeWidth: 3,
                      ),
                    ),
                  ],
                  if (membersValue.hasError || guestsValue.hasError) ...[
                    const SizedBox(height: 14),
                    const Text(
                      'Unable to load the group participants.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'Farsan',
                        color: AppColours.deleteRed,
                        fontSize: 18,
                      ),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: () {
                        ref.invalidate(groupMembersProvider(widget.group.id));
                        ref.invalidate(groupGuestsProvider(widget.group.id));
                      },
                      style: AppStyles.neutralActionButton,
                      icon: const Icon(Icons.refresh_rounded, size: 17),
                      label: const Text('Try again'),
                    ),
                  ],
                  const SizedBox(height: 26),
                  AppFormFieldShadow(
                    child: TextFormField(
                      controller: _noteController,
                      enabled: !isSaving,
                      maxLength: 500,
                      minLines: 2,
                      maxLines: 4,
                      style: const TextStyle(
                        fontFamily: 'Farsan',
                        color: AppColours.ink,
                        fontSize: 18,
                        letterSpacing: 0.5,
                      ),
                      decoration: AppStyles.formFieldDecoration(
                        labelText: 'Notes (optional)',
                      ),
                    ),
                  ),
                  const SizedBox(height: 34),
                  FilledButton.icon(
                    onPressed: canSave ? _save : null,
                    style: AppStyles.primaryActionButton,
                    icon: isSaving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              color: AppColours.ink,
                              strokeWidth: 2,
                            ),
                          )
                        : const Icon(Icons.save_outlined, size: 17),
                    label: Text(
                      isSaving
                          ? 'Saving...'
                          : _isEditing
                          ? 'Update group expense'
                          : 'Save group expense',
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

class _TotalPreviewCard extends StatelessWidget {
  const _TotalPreviewCard({
    required this.formattedTotal,
    required this.participantCount,
  });

  final String formattedTotal;
  final int participantCount;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 13, 18, 14),
      decoration: AppStyles.outlinedSurface(
        color: AppColours.signInYellow,
        radius: 19,
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: const BoxDecoration(
              color: AppColours.paleYellow,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: const Icon(
              Icons.receipt_long_outlined,
              color: AppColours.ink,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Text(
              'Total expense',
              style: TextStyle(
                fontFamily: 'Farsan',
                color: AppColours.ink,
                fontSize: 19,
                letterSpacing: 0.5,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              ResponsiveAmountText(
                amount: formattedTotal,
                maximumWidth: 130,
                style: const TextStyle(
                  fontFamily: 'Farsan',
                  color: AppColours.ink,
                  fontSize: 21,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                participantCount == 0
                    ? 'No participants'
                    : '$participantCount participant${participantCount == 1 ? '' : 's'}',
                style: const TextStyle(
                  fontFamily: 'Farsan',
                  color: AppColours.mutedText,
                  fontSize: 15,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ParticipantOption {
  const _ParticipantOption({
    required this.id,
    required this.name,
    required this.description,
  });

  final String id;
  final String name;
  final String description;
}

class _ParticipantSelectionCard extends StatelessWidget {
  const _ParticipantSelectionCard({
    required this.members,
    required this.guests,
    required this.selectedParticipantIds,
    required this.errorText,
    required this.enabled,
    required this.onChanged,
  });

  final List<GroupMember> members;
  final List<GroupGuest> guests;
  final Set<String> selectedParticipantIds;
  final String? errorText;
  final bool enabled;
  final void Function(String participantId, bool selected) onChanged;

  @override
  Widget build(BuildContext context) {
    final participants = <_ParticipantOption>[
      for (final member in members)
        _ParticipantOption(
          id: member.userId,
          name: member.displayNameSnapshot,
          description: member.role == GroupMemberRole.owner
              ? 'Group owner'
              : 'Group member',
        ),
      for (final guest in guests)
        _ParticipantOption(
          id: guest.guestId,
          name: guest.displayName,
          description: 'Guest participant',
        ),
    ];

    return Material(
      color: AppColours.white,
      elevation: 4,
      shadowColor: const Color(0x40000000),
      shape: RoundedRectangleBorder(
        side: AppStyles.thinOutline,
        borderRadius: BorderRadius.circular(19),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(17, 13, 17, 11),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Split between',
                  style: TextStyle(
                    fontFamily: 'Farsan',
                    color: AppColours.ink,
                    fontSize: 20,
                    letterSpacing: 0.5,
                  ),
                ),
                SizedBox(height: 3),
                Text(
                  'Select who shared this expense.',
                  style: TextStyle(
                    fontFamily: 'Farsan',
                    color: AppColours.mutedText,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
          ),
          const Divider(
            height: 1,
            thickness: 1,
            color: AppColours.progressTrack,
          ),
          if (participants.isEmpty)
            const Padding(
              padding: EdgeInsets.all(18),
              child: Text(
                'No active participants are available.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Farsan',
                  color: AppColours.mutedText,
                  fontSize: 18,
                ),
              ),
            )
          else
            for (var index = 0; index < participants.length; index++) ...[
              CheckboxListTile(
                value: selectedParticipantIds.contains(participants[index].id),
                enabled: enabled,
                dense: true,
                controlAffinity: ListTileControlAffinity.leading,
                activeColor: AppColours.signInYellow,
                checkColor: AppColours.ink,
                side: const BorderSide(color: AppColours.ink, width: 1),
                title: Text(
                  participants[index].name,
                  style: const TextStyle(
                    fontFamily: 'Farsan',
                    color: AppColours.ink,
                    fontSize: 18,
                    letterSpacing: 0.4,
                  ),
                ),
                subtitle: Text(
                  participants[index].description,
                  style: const TextStyle(
                    fontFamily: 'Farsan',
                    color: AppColours.mutedText,
                    fontSize: 15,
                  ),
                ),
                onChanged: (selected) {
                  onChanged(participants[index].id, selected ?? false);
                },
              ),
              if (index != participants.length - 1)
                const Divider(
                  height: 1,
                  thickness: 1,
                  indent: 54,
                  color: AppColours.progressTrack,
                ),
            ],
          if (errorText != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(17, 8, 17, 13),
              child: Text(
                errorText!,
                style: const TextStyle(
                  fontFamily: 'Farsan',
                  color: AppColours.deleteRed,
                  fontSize: 16,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _UnequalSharesCard extends StatelessWidget {
  const _UnequalSharesCard({
    required this.members,
    required this.guests,
    required this.selectedParticipantIds,
    required this.controllers,
    required this.subtotalMinor,
    required this.currency,
    required this.enabled,
    required this.validator,
    required this.onSharesChanged,
  });

  final List<GroupMember> members;
  final List<GroupGuest> guests;
  final Set<String> selectedParticipantIds;
  final Map<String, TextEditingController> controllers;
  final int subtotalMinor;
  final String currency;
  final bool enabled;
  final String? Function(String?) validator;
  final VoidCallback onSharesChanged;

  @override
  Widget build(BuildContext context) {
    final participants =
        <_ParticipantOption>[
              for (final member in members)
                _ParticipantOption(
                  id: member.userId,
                  name: member.displayNameSnapshot,
                  description: 'Registered member',
                ),
              for (final guest in guests)
                _ParticipantOption(
                  id: guest.guestId,
                  name: guest.displayName,
                  description: 'Guest participant',
                ),
            ]
            .where(
              (participant) => selectedParticipantIds.contains(participant.id),
            )
            .toList();

    if (participants.isNotEmpty) {
      final enteredTotal = participants.take(participants.length - 1).fold<int>(
        0,
        (total, participant) {
          final controller = controllers[participant.id];
          final shareMinor = MoneyInputParser.parseToMinorUnits(
            controller?.text ?? '',
          );

          return total + (shareMinor ?? 0);
        },
      );

      final remainingMinor = subtotalMinor - enteredTotal;
      final calculatedMinor = remainingMinor > 0 ? remainingMinor : 0;
      final calculatedText = (calculatedMinor / 100).toStringAsFixed(2);
      final finalController = controllers[participants.last.id];

      if (finalController != null && finalController.text != calculatedText) {
        finalController.value = TextEditingValue(
          text: calculatedText,
          selection: TextSelection.collapsed(offset: calculatedText.length),
        );
      }
    }

    return Material(
      color: AppColours.white,
      elevation: 4,
      shadowColor: const Color(0x40000000),
      shape: RoundedRectangleBorder(
        side: AppStyles.thinOutline,
        borderRadius: BorderRadius.circular(19),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(17, 15, 17, 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Participant shares',
              style: TextStyle(
                fontFamily: 'Farsan',
                color: AppColours.ink,
                fontSize: 20,
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: 3),
            const Text(
              "Enter each participant's share before tax and service charges. "
              'The final share is calculated automatically.',
              style: TextStyle(
                fontFamily: 'Farsan',
                color: AppColours.mutedText,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 18),
            for (var index = 0; index < participants.length; index++) ...[
              Builder(
                builder: (context) {
                  final participant = participants[index];
                  final isFinalParticipant = index == participants.length - 1;

                  return AppFormFieldShadow(
                    child: TextFormField(
                      controller: controllers[participant.id],
                      enabled: enabled,
                      readOnly: isFinalParticipant,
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
                      decoration:
                          AppStyles.formFieldDecoration(
                            labelText: isFinalParticipant
                                ? '${participant.name} (remaining share)'
                                : participant.name,
                            prefixText: '$currency ',
                          ).copyWith(
                            helperText: isFinalParticipant
                                ? 'Calculated automatically'
                                : null,
                          ),
                      validator: validator,
                      onChanged: isFinalParticipant
                          ? null
                          : (_) => onSharesChanged(),
                    ),
                  );
                },
              ),
              if (index != participants.length - 1) const SizedBox(height: 18),
            ],
          ],
        ),
      ),
    );
  }
}

class _LineItemAssignmentsCard extends StatelessWidget {
  const _LineItemAssignmentsCard({
    required this.items,
    required this.members,
    required this.guests,
    required this.selectedParticipantIds,
    required this.assignments,
    required this.currency,
    required this.enabled,
    required this.onChanged,
  });

  final List<ReceiptLineItem> items;
  final List<GroupMember> members;
  final List<GroupGuest> guests;
  final Set<String> selectedParticipantIds;
  final Map<int, Set<String>> assignments;
  final String currency;
  final bool enabled;
  final void Function(int itemIndex, String participantId, bool selected)
  onChanged;

  @override
  Widget build(BuildContext context) {
    final participants =
        <_ParticipantOption>[
              for (final member in members)
                _ParticipantOption(
                  id: member.userId,
                  name: member.displayNameSnapshot,
                  description: 'Registered member',
                ),
              for (final guest in guests)
                _ParticipantOption(
                  id: guest.guestId,
                  name: guest.displayName,
                  description: 'Guest participant',
                ),
            ]
            .where(
              (participant) => selectedParticipantIds.contains(participant.id),
            )
            .toList();

    return Material(
      color: AppColours.white,
      elevation: 4,
      shadowColor: const Color(0x40000000),
      shape: RoundedRectangleBorder(
        side: AppStyles.thinOutline,
        borderRadius: BorderRadius.circular(19),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(17, 15, 17, 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Item assignments',
              style: TextStyle(
                fontFamily: 'Farsan',
                color: AppColours.ink,
                fontSize: 20,
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: 3),
            const Text(
              'Select the participants sharing each item.',
              style: TextStyle(
                fontFamily: 'Farsan',
                color: AppColours.mutedText,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 18),
            if (participants.isEmpty)
              const Text(
                'Select at least one participant before assigning items.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Farsan',
                  color: AppColours.mutedText,
                  fontSize: 17,
                ),
              )
            else
              for (
                var itemIndex = 0;
                itemIndex < items.length;
                itemIndex++
              ) ...[
                Text(
                  items[itemIndex].name,
                  style: const TextStyle(
                    fontFamily: 'Farsan',
                    color: AppColours.ink,
                    fontSize: 19,
                    letterSpacing: 0.4,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  Money(
                    minorUnits: items[itemIndex].subtotalMinor,
                    currency: currency,
                  ).formatted,
                  style: const TextStyle(
                    fontFamily: 'Farsan',
                    color: AppColours.mutedText,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 7,
                  children: [
                    for (final participant in participants)
                      FilterChip(
                        label: Text(
                          participant.name,
                          style: const TextStyle(
                            fontFamily: 'Farsan',
                            color: AppColours.ink,
                            fontSize: 16,
                          ),
                        ),
                        selected:
                            assignments[itemIndex]?.contains(participant.id) ??
                            false,
                        selectedColor: AppColours.signInYellow,
                        checkmarkColor: AppColours.ink,
                        backgroundColor: AppColours.white,
                        side: AppStyles.thinOutline,
                        onSelected: enabled
                            ? (selected) {
                                onChanged(itemIndex, participant.id, selected);
                              }
                            : null,
                      ),
                  ],
                ),
                if (itemIndex != items.length - 1) ...[
                  const SizedBox(height: 13),
                  const Divider(
                    height: 1,
                    thickness: 1,
                    color: AppColours.progressTrack,
                  ),
                  const SizedBox(height: 13),
                ],
              ],
          ],
        ),
      ),
    );
  }
}
