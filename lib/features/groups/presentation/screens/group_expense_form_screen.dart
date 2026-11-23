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
import '../../../personal_transactions/domain/entities/transaction_category.dart';
import '../../../receipt_processing/application/receipt_extraction_controller.dart';
import '../../../receipt_processing/application/receipt_processing_controller.dart';
import '../../../receipt_processing/domain/entities/receipt_draft.dart';
import '../../../receipt_processing/domain/entities/receipt_line_item.dart';
import '../../../receipt_processing/presentation/widgets/receipt_breakdown_card.dart';

class GroupExpenseFormScreen extends ConsumerStatefulWidget {
  const GroupExpenseFormScreen({required this.group, super.key});

  final ExpenseGroup group;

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
  final _taxController = TextEditingController();
  final _serviceChargeController = TextEditingController();
  final _noteController = TextEditingController();

  final Set<String> _selectedParticipantIds = {};

  String? _payerId;
  String? _participantError;
  DateTime _occurredAt = DateTime.now();
  ReceiptDraft? _receiptDraft;
  bool _isReceiptAssisted = false;

  @override
  void dispose() {
    _titleController.dispose();
    _subtotalController.dispose();
    _taxController.dispose();
    _serviceChargeController.dispose();
    _noteController.dispose();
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

  int get _serviceChargeMinor {
    return _parseAmount(_serviceChargeController.text);
  }

  int get _totalMinor {
    return _subtotalMinor + _taxMinor + _serviceChargeMinor;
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

  void _toggleParticipant(String userId, bool selected) {
    setState(() {
      if (selected) {
        _selectedParticipantIds.add(userId);
      } else {
        _selectedParticipantIds.remove(userId);
      }

      if (_selectedParticipantIds.isNotEmpty) {
        _participantError = null;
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
      _subtotalController.text = _formatInputAmount(draft.subtotalMinor);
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
      categoryId: 'expense_other',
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

    if (receipt != null &&
        (receipt.subtotalMinor != _subtotalMinor ||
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

    final succeeded = await ref
        .read(groupExpenseControllerProvider.notifier)
        .createExpense(
          groupId: widget.group.id,
          title: _titleController.text,
          payerId: payerId,
          participantIds: _selectedParticipantIds.toList(),
          subtotalMinor: _subtotalMinor,
          taxMinor: _taxMinor,
          serviceChargeMinor: _serviceChargeMinor,
          currency: widget.group.defaultCurrency,
          occurredAt: _occurredAt,
          lineItems: receipt?.lineItems ?? const <ReceiptLineItem>[],
          aiAssisted: receipt?.aiAssisted ?? false,
          note: _noteController.text,
        );

    if (!mounted) {
      return;
    }

    if (succeeded) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Group expense saved successfully.',
            style: TextStyle(fontFamily: 'Farsan', fontSize: 18),
          ),
        ),
      );

      Navigator.of(context).pop(true);
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Unable to save the group expense. Please try again.',
          style: TextStyle(fontFamily: 'Farsan', fontSize: 18),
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
      title: 'Add group expense',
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
                      'Expense details',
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
                      label: const Text('Add item details'),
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
                      'Expense details',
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
                    child: TextFormField(
                      controller: _subtotalController,
                      enabled: !isSaving,
                      readOnly: _receiptDraft != null,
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
                      controller: _taxController,
                      enabled: !isSaving,
                      readOnly: _receiptDraft != null,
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
                      'Split details',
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
                      onChanged: isSaving
                          ? null
                          : (value) {
                              setState(() {
                                _payerId = value;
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
                    label: Text(isSaving ? 'Saving...' : 'Save group expense'),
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
                  'Select the members and guests sharing this expense.',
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
