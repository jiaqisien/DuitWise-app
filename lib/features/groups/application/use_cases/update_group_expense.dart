import '../../domain/entities/group_enums.dart';
import '../../domain/entities/group_expense.dart';
import '../../domain/entities/group_expense_allocation.dart';
import '../../domain/entities/group_expense_item.dart';
import '../../domain/repositories/group_expense_repository.dart';

class UpdateGroupExpense {
  UpdateGroupExpense(this._repository);

  final GroupExpenseRepository _repository;

  Future<void> call({
    required GroupExpense expense,
    required List<GroupExpenseAllocation> allocations,
    required List<GroupExpenseItem> items,
  }) async {
    if (expense.id.isEmpty || expense.groupId.isEmpty) {
      throw ArgumentError('The group expense reference is required.');
    }

    if (expense.settlementStatus != GroupExpenseSettlementStatus.unsettled) {
      throw StateError('Only an unsettled group expense can be edited.');
    }

    if (allocations.isEmpty) {
      throw ArgumentError('At least one allocation is required.');
    }

    final participantIds = expense.participantIds.toSet();

    final allocationIds = allocations
        .map((allocation) => allocation.userId)
        .toSet();

    if (allocationIds.length != allocations.length ||
        allocationIds.length != participantIds.length ||
        !allocationIds.containsAll(participantIds)) {
      throw ArgumentError(
        'The allocations must match the selected participants.',
      );
    }

    final hasInvalidAllocation = allocations.any((allocation) {
      if (allocation.expenseId != expense.id) {
        return true;
      }

      final isPayerAllocation = allocation.userId == expense.payerId;

      if (isPayerAllocation) {
        return allocation.settledMinor != allocation.shareMinor ||
            allocation.outstandingMinor != 0 ||
            allocation.status != GroupAllocationStatus.settled;
      }

      if (allocation.shareMinor == 0) {
        return allocation.settledMinor != 0 ||
            allocation.outstandingMinor != 0 ||
            allocation.status != GroupAllocationStatus.settled;
      }

      return allocation.settledMinor != 0 ||
          allocation.outstandingMinor != allocation.shareMinor ||
          allocation.status != GroupAllocationStatus.unpaid;
    });

    if (hasInvalidAllocation) {
      throw ArgumentError('One or more expense allocations are invalid.');
    }

    final allocatedTotal = allocations.fold<int>(
      0,
      (total, allocation) => total + allocation.shareMinor,
    );

    if (allocatedTotal != expense.totalMinor) {
      throw ArgumentError('The allocated amount must equal the expense total.');
    }

    if (items.length > 100) {
      throw ArgumentError('An expense cannot contain more than 100 items.');
    }

    final itemIds = items.map((item) => item.id).toSet();

    if (itemIds.length != items.length) {
      throw ArgumentError('An expense item was added more than once.');
    }

    final hasInvalidItem = items.any(
      (item) =>
          item.expenseId != expense.id ||
          item.name.trim().isEmpty ||
          item.quantity <= 0 ||
          item.unitAmountMinor < 0 ||
          item.subtotalMinor != item.unitAmountMinor * item.quantity,
    );

    if (hasInvalidItem) {
      throw ArgumentError('One or more expense items are invalid.');
    }

    if (items.isNotEmpty) {
      final itemSubtotal = items.fold<int>(
        0,
        (total, item) => total + item.subtotalMinor,
      );

      if (itemSubtotal != expense.subtotalMinor) {
        throw ArgumentError(
          'The item subtotal must equal the expense subtotal.',
        );
      }
    }

    if (expense.splitMethod == GroupExpenseSplitMethod.lineItem &&
        items.isEmpty) {
      throw ArgumentError('Line item splitting requires expense items.');
    }

    await _repository.updateGroupExpense(
      expense: expense,
      allocations: allocations,
      items: items,
    );
  }
}
