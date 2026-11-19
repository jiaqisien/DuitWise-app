import 'package:flutter/material.dart';

import '../../../../app/app_colours.dart';
import '../../../../core/domain/value_objects/money.dart';
import '../../../../core/presentation/widgets/responsive_amount_text.dart';
import '../../domain/entities/group_enums.dart';
import '../../domain/entities/group_expense.dart';

class GroupExpenseListTile extends StatelessWidget {
  const GroupExpenseListTile({
    required this.expense,
    required this.payerName,
    super.key,
  });

  final GroupExpense expense;
  final String payerName;

  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');

    return '$day/$month/${date.year}';
  }

  String get _statusLabel {
    return switch (expense.settlementStatus) {
      GroupExpenseSettlementStatus.unsettled => 'Unsettled',
      GroupExpenseSettlementStatus.partiallySettled => 'Partly settled',
      GroupExpenseSettlementStatus.settled => 'Settled',
    };
  }

  Color get _statusColour {
    return switch (expense.settlementStatus) {
      GroupExpenseSettlementStatus.unsettled => AppColours.deleteRed,
      GroupExpenseSettlementStatus.partiallySettled => AppColours.chartAmber,
      GroupExpenseSettlementStatus.settled => AppColours.activeGreen,
    };
  }

  @override
  Widget build(BuildContext context) {
    final formattedAmount = Money(
      minorUnits: expense.totalMinor,
      currency: expense.currency,
    ).formatted;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 14, 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: const BoxDecoration(
              color: AppColours.paleYellow,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: const Icon(
              Icons.receipt_long_outlined,
              color: AppColours.ink,
              size: 21,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  expense.title,
                  softWrap: true,
                  style: const TextStyle(
                    fontFamily: 'Farsan',
                    color: AppColours.ink,
                    fontSize: 19,
                    height: 1.1,
                    letterSpacing: 0.4,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Paid by $payerName',
                  softWrap: true,
                  style: const TextStyle(
                    fontFamily: 'Farsan',
                    color: AppColours.mutedText,
                    fontSize: 16,
                    height: 1.1,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '${_formatDate(expense.occurredAt)} · '
                  '${expense.participantIds.length} participant'
                  '${expense.participantIds.length == 1 ? '' : 's'}',
                  softWrap: true,
                  style: const TextStyle(
                    fontFamily: 'Farsan',
                    color: AppColours.mutedText,
                    fontSize: 15,
                    height: 1.1,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              ResponsiveAmountText(
                amount: formattedAmount,
                maximumWidth: 105,
                style: const TextStyle(
                  fontFamily: 'Farsan',
                  color: AppColours.ink,
                  fontSize: 19,
                  letterSpacing: 0.4,
                ),
              ),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColours.white,
                  border: Border.all(color: _statusColour, width: 1),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  _statusLabel,
                  style: TextStyle(
                    fontFamily: 'Farsan',
                    color: _statusColour,
                    fontSize: 14,
                    height: 1,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
