import '../../domain/entities/group_expense.dart';
import '../../domain/entities/group_expense_allocation.dart';
import '../../domain/repositories/group_expense_repository.dart';

class CreateGroupExpense {
  CreateGroupExpense(this._repository);

  final GroupExpenseRepository _repository;

  Future<String> call({
    required GroupExpense expense,
    required List<GroupExpenseAllocation> allocations,
  }) {
    _validateExpense(expense: expense, allocations: allocations);

    return _repository.createGroupExpense(
      expense: expense,
      allocations: allocations,
    );
  }

  void _validateExpense({
    required GroupExpense expense,
    required List<GroupExpenseAllocation> allocations,
  }) {
    if (allocations.isEmpty) {
      throw ArgumentError('At least one allocation is required.');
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

    final hasIncorrectExpenseId = allocations.any(
      (allocation) => allocation.expenseId != expense.id,
    );

    if (hasIncorrectExpenseId) {
      throw ArgumentError('Every allocation must reference the same expense.');
    }
  }
}
