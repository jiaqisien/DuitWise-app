// This calculator builds allocations from each participant's entered subtotal.

import '../entities/group_enums.dart';
import '../entities/group_expense_allocation.dart';

class UnequalGroupExpenseSplitCalculator {
  const UnequalGroupExpenseSplitCalculator();

  List<GroupExpenseAllocation> calculate({
    required String expenseId,
    required String payerId,
    required List<String> participantIds,
    required Map<String, int> subtotalSharesByParticipant,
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

    if (subtotalMinor <= 0 ||
        discountMinor < 0 ||
        discountMinor > subtotalMinor ||
        taxMinor < 0 ||
        serviceChargeMinor < 0) {
      throw ArgumentError('The expense amounts are invalid.');
    }

    final participantSet = participantIds.toSet();
    final shareParticipantSet = subtotalSharesByParticipant.keys.toSet();

    if (participantSet.length != shareParticipantSet.length ||
        !participantSet.containsAll(shareParticipantSet)) {
      throw ArgumentError(
        'Every selected participant must have one unequal share.',
      );
    }

    final subtotalShares = participantIds
        .map((participantId) {
          return subtotalSharesByParticipant[participantId]!;
        })
        .toList(growable: false);

    if (subtotalShares.any((share) => share <= 0)) {
      throw ArgumentError('Every unequal share must be greater than zero.');
    }

    final enteredSubtotal = subtotalShares.fold<int>(
      0,
      (total, share) => total + share,
    );

    if (enteredSubtotal != subtotalMinor) {
      throw ArgumentError(
        'The unequal shares must equal the expense subtotal.',
      );
    }

    final taxShares = _allocateProportionally(
      amountMinor: taxMinor,
      weights: subtotalShares,
      totalWeight: subtotalMinor,
    );

    final discountShares = _allocateProportionally(
      amountMinor: discountMinor,
      weights: subtotalShares,
      totalWeight: subtotalMinor,
    );

    final serviceChargeShares = _allocateProportionally(
      amountMinor: serviceChargeMinor,
      weights: subtotalShares,
      totalWeight: subtotalMinor,
    );

    return List.generate(participantIds.length, (index) {
      final participantId = participantIds[index];
      final participantSubtotal = subtotalShares[index];
      final participantDiscount = discountShares[index];
      final participantTax = taxShares[index];
      final participantServiceCharge = serviceChargeShares[index];

      final shareMinor =
          participantSubtotal -
          participantDiscount +
          participantTax +
          participantServiceCharge;

      final isSettled = participantId == payerId;

      return GroupExpenseAllocation(
        expenseId: expenseId,
        userId: participantId,
        itemSubtotalMinor: participantSubtotal,
        discountMinor: participantDiscount,
        taxMinor: participantTax,
        serviceChargeMinor: participantServiceCharge,
        shareMinor: shareMinor,
        settledMinor: isSettled ? shareMinor : 0,
        outstandingMinor: isSettled ? 0 : shareMinor,
        status: isSettled
            ? GroupAllocationStatus.settled
            : GroupAllocationStatus.unpaid,
      );
    }, growable: false);
  }

  List<int> _allocateProportionally({
    required int amountMinor,
    required List<int> weights,
    required int totalWeight,
  }) {
    if (amountMinor == 0) {
      return List<int>.filled(weights.length, 0, growable: false);
    }

    final allocations = weights
        .map((weight) {
          return amountMinor * weight ~/ totalWeight;
        })
        .toList(growable: false);

    final allocatedTotal = allocations.fold<int>(
      0,
      (total, allocation) => total + allocation,
    );

    final remainingMinor = amountMinor - allocatedTotal;

    final orderedIndexes = List<int>.generate(weights.length, (index) => index)
      ..sort((firstIndex, secondIndex) {
        final firstRemainder = (amountMinor * weights[firstIndex]).remainder(
          totalWeight,
        );
        final secondRemainder = (amountMinor * weights[secondIndex]).remainder(
          totalWeight,
        );

        final remainderComparison = secondRemainder.compareTo(firstRemainder);

        return remainderComparison != 0
            ? remainderComparison
            : firstIndex.compareTo(secondIndex);
      });

    for (var index = 0; index < remainingMinor; index++) {
      final participantIndex = orderedIndexes[index];
      allocations[participantIndex]++;
    }

    return allocations;
  }
}
