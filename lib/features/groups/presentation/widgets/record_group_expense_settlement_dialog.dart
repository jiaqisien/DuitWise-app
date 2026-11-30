import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/app_colours.dart';
import '../../../../app/app_styles.dart';
import '../../../../core/presentation/formatters/money_input_parser.dart';
import '../../../../core/presentation/widgets/app_form_field_shadow.dart';
import '../../../personal_transactions/domain/entities/personal_transaction_enums.dart';
import '../../../personal_transactions/presentation/extensions/personal_transaction_display_extensions.dart';
import '../../application/group_expense_controller.dart';
import '../../domain/entities/group_expense.dart';
import '../../domain/entities/group_expense_allocation.dart';

class RecordGroupExpenseSettlementDialog extends ConsumerStatefulWidget {
  const RecordGroupExpenseSettlementDialog({
    required this.expense,
    required this.allocation,
    required this.participantName,
    super.key,
  });

  final GroupExpense expense;
  final GroupExpenseAllocation allocation;
  final String participantName;

  @override
  ConsumerState<RecordGroupExpenseSettlementDialog> createState() {
    return _RecordGroupExpenseSettlementDialogState();
  }
}

class _RecordGroupExpenseSettlementDialogState
    extends ConsumerState<RecordGroupExpenseSettlementDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _amountController;

  PaymentMethod _paymentMethod = PaymentMethod.cash;
  var _attemptedSubmission = false;

  @override
  void initState() {
    super.initState();

    _amountController = TextEditingController(
      text: (widget.allocation.outstandingMinor / 100).toStringAsFixed(2),
    );
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  String? _validateAmount(String? value) {
    final amountMinor = MoneyInputParser.parseToMinorUnits(value ?? '');

    if (amountMinor == null || amountMinor <= 0) {
      return 'Enter a valid payment amount.';
    }

    if (amountMinor > widget.allocation.outstandingMinor) {
      return 'The amount exceeds the outstanding balance.';
    }

    return null;
  }

  Future<void> _submit() async {
    setState(() {
      _attemptedSubmission = true;
    });

    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    final amountMinor = MoneyInputParser.parseToMinorUnits(
      _amountController.text,
    );

    if (amountMinor == null) {
      return;
    }

    final success = await ref
        .read(groupExpenseControllerProvider.notifier)
        .recordSettlement(
          groupId: widget.expense.groupId,
          expenseId: widget.expense.id,
          payerId: widget.expense.payerId,
          participantId: widget.allocation.userId,
          amountMinor: amountMinor,
          currency: widget.expense.currency,
          paymentMethod: _paymentMethod,
          paidAt: DateTime.now(),
        );

    if (!mounted || !success) {
      return;
    }

    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final controllerState = ref.watch(groupExpenseControllerProvider);

    final isSaving = controllerState.isLoading;

    return Dialog(
      backgroundColor: AppColours.paleYellow,
      shape: RoundedRectangleBorder(
        side: const BorderSide(color: AppColours.ink, width: 1),
        borderRadius: BorderRadius.circular(19),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 350),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(22, 18, 22, 22),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Record payment',
                        style: TextStyle(
                          fontFamily: 'Farsan',
                          color: AppColours.ink,
                          fontSize: 27,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: isSaving
                          ? null
                          : () => Navigator.of(context).pop(),
                      icon: const Icon(
                        Icons.close_rounded,
                        color: AppColours.ink,
                      ),
                    ),
                  ],
                ),
                Text(
                  '${widget.participantName} has made a payment.',
                  style: const TextStyle(
                    fontFamily: 'Farsan',
                    color: AppColours.mutedText,
                    fontSize: 17,
                  ),
                ),
                const SizedBox(height: 22),
                AppFormFieldShadow(
                  child: TextFormField(
                    controller: _amountController,
                    enabled: !isSaving,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    style: const TextStyle(
                      fontFamily: 'Farsan',
                      color: AppColours.ink,
                      fontSize: 18,
                    ),
                    decoration: AppStyles.formFieldDecoration(
                      labelText: 'Payment amount',
                      prefixText: '${widget.expense.currency} ',
                    ),
                    validator: _validateAmount,
                  ),
                ),
                const SizedBox(height: 18),
                AppFormFieldShadow(
                  child: DropdownButtonFormField<PaymentMethod>(
                    initialValue: _paymentMethod,
                    isExpanded: true,
                    menuMaxHeight: 300,
                    decoration: AppStyles.formFieldDecoration(
                      labelText: 'Payment method',
                    ),
                    dropdownColor: AppColours.white,
                    style: const TextStyle(
                      fontFamily: 'Farsan',
                      color: AppColours.ink,
                      fontSize: 18,
                    ),
                    items: PaymentMethod.values
                        .map(
                          (method) => DropdownMenuItem(
                            value: method,
                            child: Text(method.label),
                          ),
                        )
                        .toList(growable: false),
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
                if (_attemptedSubmission && controllerState.hasError) ...[
                  const SizedBox(height: 14),
                  const Text(
                    'Unable to record the payment. Please try again.',
                    style: TextStyle(
                      fontFamily: 'Farsan',
                      color: AppColours.deleteRed,
                      fontSize: 17,
                    ),
                  ),
                ],
                const SizedBox(height: 24),
                FilledButton.icon(
                  onPressed: isSaving ? null : _submit,
                  style: AppStyles.primaryActionButton,
                  icon: isSaving
                      ? const SizedBox(
                          width: 17,
                          height: 17,
                          child: CircularProgressIndicator(
                            color: AppColours.ink,
                            strokeWidth: 2,
                          ),
                        )
                      : const Icon(Icons.payments_outlined, size: 18),
                  label: Text(isSaving ? 'Recording...' : 'Record payment'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
