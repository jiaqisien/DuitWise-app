// This calculator builds participant allocations from assigned expense items.

import '../entities/group_enums.dart';
import '../entities/group_expense_allocation.dart';
import '../entities/group_expense_item.dart';

class LineItemGroupExpenseSplitCalculator {
  const LineItemGroupExpenseSplitCalculator();

  List<GroupExpenseAllocation> calculate({
    required String expenseId,
    required String payerId,
    required List<String> participantIds,
    required List<GroupExpenseItem> items,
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

    if (items.isEmpty) {
      throw ArgumentError('Line-item splitting requires item details.');
    }

    if (subtotalMinor <= 0 ||
        discountMinor < 0 ||
        discountMinor > subtotalMinor ||
        taxMinor < 0 ||
        serviceChargeMinor < 0) {
      throw ArgumentError('The expense amounts are invalid.');
    }

    final participantSet = participantIds.toSet();

    final hasInvalidItem = items.any((item) {
      final assignedParticipantIds = item.participantIds;

      return item.expenseId != expenseId ||
          item.subtotalMinor < 0 ||
          assignedParticipantIds.isEmpty ||
          assignedParticipantIds.toSet().length !=
              assignedParticipantIds.length ||
          assignedParticipantIds.any(
            (participantId) =>
                participantId.isEmpty ||
                !participantSet.contains(participantId),
          );
    });

    if (hasInvalidItem) {
      throw ArgumentError(
        'Every item must be assigned to valid selected participants.',
      );
    }

    final itemSubtotalTotal = items.fold<int>(
      0,
      (total, item) => total + item.subtotalMinor,
    );

    if (itemSubtotalTotal != subtotalMinor) {
      throw ArgumentError('The item subtotal must equal the expense subtotal.');
    }

    final assignedParticipantIds = items
        .expand((item) => item.participantIds)
        .toSet();

    if (assignedParticipantIds.length != participantSet.length ||
        !assignedParticipantIds.containsAll(participantSet)) {
      throw ArgumentError(
        'Every selected participant must be assigned to an item.',
      );
    }

    final subtotalSharesByParticipant = <String, int>{
      for (final participantId in participantIds) participantId: 0,
    };

    for (final item in items) {
      final itemShares = _divideAmount(
        item.subtotalMinor,
        item.participantIds.length,
      );

      for (var index = 0; index < item.participantIds.length; index++) {
        final participantId = item.participantIds[index];

        subtotalSharesByParticipant[participantId] =
            subtotalSharesByParticipant[participantId]! + itemShares[index];
      }
    }

    final subtotalShares = participantIds
        .map((participantId) {
          return subtotalSharesByParticipant[participantId]!;
        })
        .toList(growable: false);

    if (subtotalShares.any((share) => share <= 0)) {
      throw ArgumentError(
        'Every selected participant must have a positive item share.',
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

  List<int> _divideAmount(int amountMinor, int participantCount) {
    final baseShare = amountMinor ~/ participantCount;
    final remainingMinor = amountMinor.remainder(participantCount);

    return List.generate(
      participantCount,
      (index) => baseShare + (index < remainingMinor ? 1 : 0),
      growable: false,
    );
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
