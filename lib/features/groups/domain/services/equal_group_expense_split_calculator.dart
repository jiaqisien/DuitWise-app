// This calculator divides a group expense equally among selected participants.

import '../entities/group_enums.dart';
import '../entities/group_expense_allocation.dart';

class EqualGroupExpenseSplitCalculator {
  const EqualGroupExpenseSplitCalculator();

  List<GroupExpenseAllocation> calculate({
    required String expenseId,
    required String payerId,
    required List<String> participantIds,
    required int subtotalMinor,
    int discountMinor = 0,
    required int taxMinor,
    required int serviceChargeMinor,
  }) {
    if (expenseId.isEmpty) {
      throw ArgumentError('The expense ID is required.');
    }

    if (payerId.isEmpty) {
      throw ArgumentError('The payer is required.');
    }

    if (participantIds.isEmpty) {
      throw ArgumentError('At least one participant is required.');
    }

    if (participantIds.any((participantId) => participantId.isEmpty)) {
      throw ArgumentError('Every participant must have a valid ID.');
    }

    if (participantIds.toSet().length != participantIds.length) {
      throw ArgumentError('The participant list contains duplicates.');
    }

    if (subtotalMinor < 0 ||
        discountMinor < 0 ||
        discountMinor > subtotalMinor ||
        taxMinor < 0 ||
        serviceChargeMinor < 0) {
      throw ArgumentError('Expense amounts cannot be negative.');
    }

    final participantCount = participantIds.length;
    final subtotalShares = _divideAmount(subtotalMinor, participantCount);
    final discountShares = _divideAmount(discountMinor, participantCount);
    final taxShares = _divideAmount(taxMinor, participantCount);
    final serviceChargeShares = _divideAmount(
      serviceChargeMinor,
      participantCount,
    );

    return List.generate(participantCount, (index) {
      final userId = participantIds[index];
      final itemSubtotalMinor = subtotalShares[index];
      final allocatedDiscountMinor = discountShares[index];
      final allocatedTaxMinor = taxShares[index];
      final allocatedServiceChargeMinor = serviceChargeShares[index];

      final shareMinor =
          itemSubtotalMinor -
          allocatedDiscountMinor +
          allocatedTaxMinor +
          allocatedServiceChargeMinor;

      final isAlreadySettled = userId == payerId || shareMinor == 0;
      final settledMinor = isAlreadySettled ? shareMinor : 0;
      final outstandingMinor = shareMinor - settledMinor;

      return GroupExpenseAllocation(
        expenseId: expenseId,
        userId: userId,
        itemSubtotalMinor: itemSubtotalMinor,
        discountMinor: allocatedDiscountMinor,
        taxMinor: allocatedTaxMinor,
        serviceChargeMinor: allocatedServiceChargeMinor,
        shareMinor: shareMinor,
        settledMinor: settledMinor,
        outstandingMinor: outstandingMinor,
        status: isAlreadySettled
            ? GroupAllocationStatus.settled
            : GroupAllocationStatus.unpaid,
      );
    }, growable: false);
  }

  List<int> _divideAmount(int amountMinor, int participantCount) {
    final baseShare = amountMinor ~/ participantCount;
    final remainingMinor = amountMinor.remainder(participantCount);

    return List.generate(
      participantCount,
      (index) => baseShare + (index < remainingMinor ? 1 : 0),
      growable: false,
    );
  }
}
