import '../../domain/entities/group_expense.dart';
import '../../domain/entities/group_expense_allocation.dart';
import '../../domain/entities/group_expense_item.dart';
import '../../domain/repositories/group_expense_repository.dart';
import '../../domain/entities/group_enums.dart';

class CreateGroupExpense {
  CreateGroupExpense(this._repository);

  static const int maximumParticipants = 25;

  final GroupExpenseRepository _repository;

  Future<String> call({
    required GroupExpense expense,
    required List<GroupExpenseAllocation> allocations,
    required List<GroupExpenseItem> items,
  }) {
    _validateExpense(expense: expense, allocations: allocations, items: items);

    return _repository.createGroupExpense(
      expense: expense,
      allocations: allocations,
      items: items,
    );
  }

  void _validateExpense({
    required GroupExpense expense,
    required List<GroupExpenseAllocation> allocations,
    required List<GroupExpenseItem> items,
  }) {
    if (allocations.isEmpty) {
      throw ArgumentError('At least one allocation is required.');
    }

    if (expense.participantIds.length > maximumParticipants) {
      throw ArgumentError(
        'A group expense cannot contain more than '
        '$maximumParticipants participants.',
      );
    }

    final allocationUserIds = allocations
        .map((allocation) => allocation.userId)
        .toSet();

    final participantIds = expense.participantIds.toSet();

    if (allocationUserIds.length != allocations.length) {
      throw ArgumentError('A participant has more than one allocation.');
    }

    if (allocationUserIds.length != participantIds.length ||
        !allocationUserIds.containsAll(participantIds)) {
      throw ArgumentError(
        'Expense allocations must match the selected participants.',
      );
    }

    final allocatedTotalMinor = allocations.fold<int>(
      0,
      (total, allocation) => total + allocation.shareMinor,
    );

    if (allocatedTotalMinor != expense.totalMinor) {
      throw ArgumentError('The allocated amount must equal the expense total.');
    }

    final hasIncorrectAllocationExpenseId = allocations.any(
      (allocation) => allocation.expenseId != expense.id,
    );

    if (hasIncorrectAllocationExpenseId) {
      throw ArgumentError('Every allocation must reference the same expense.');
    }

    _validateItems(expense: expense, items: items);
  }

  void _validateItems({
    required GroupExpense expense,
    required List<GroupExpenseItem> items,
  }) {
    if (items.length > 100) {
      throw ArgumentError('An expense cannot contain more than 100 items.');
    }

    if (items.isEmpty) {
      if (expense.splitMethod == GroupExpenseSplitMethod.lineItem) {
        throw ArgumentError(
          'Line item splitting requires at least one expense item.',
        );
      }

      return;
    }

    final itemIds = items.map((item) => item.id).toSet();

    if (itemIds.length != items.length) {
      throw ArgumentError('An expense item was added more than once.');
    }

    final hasInvalidItem = items.any(
      (item) =>
          item.id.trim().isEmpty ||
          item.expenseId != expense.id ||
          item.name.trim().isEmpty ||
          item.name.trim().length > 100 ||
          item.quantity <= 0 ||
          item.unitAmountMinor < 0 ||
          item.subtotalMinor != item.unitAmountMinor * item.quantity ||
          item.categoryId.trim().isEmpty,
    );

    if (hasInvalidItem) {
      throw ArgumentError('One or more expense items are invalid.');
    }

    final selectedParticipantIds = expense.participantIds.toSet();

    if (expense.splitMethod == GroupExpenseSplitMethod.lineItem) {
      final hasInvalidAssignment = items.any((item) {
        final assignedParticipantIds = item.participantIds;

        return assignedParticipantIds.isEmpty ||
            assignedParticipantIds.toSet().length !=
                assignedParticipantIds.length ||
            !selectedParticipantIds.containsAll(assignedParticipantIds);
      });

      if (hasInvalidAssignment) {
        throw ArgumentError(
          'Every item must be assigned to valid selected participants.',
        );
      }

      final assignedParticipantIds = items
          .expand((item) => item.participantIds)
          .toSet();

      if (assignedParticipantIds.length != selectedParticipantIds.length ||
          !assignedParticipantIds.containsAll(selectedParticipantIds)) {
        throw ArgumentError(
          'Every selected participant must be assigned to an item.',
        );
      }
    } else {
      final hasUnexpectedAssignment = items.any(
        (item) => item.participantIds.isNotEmpty,
      );

      if (hasUnexpectedAssignment) {
        throw ArgumentError(
          'Item assignments are only allowed for line item splitting.',
        );
      }
    }

    final itemSubtotalMinor = items.fold<int>(
      0,
      (total, item) => total + item.subtotalMinor,
    );

    if (itemSubtotalMinor != expense.subtotalMinor) {
      throw ArgumentError('The item subtotal must equal the expense subtotal.');
    }
  }
}
