import '../../domain/repositories/group_expense_repository.dart';

class DeleteGroupExpense {
  DeleteGroupExpense(this._repository);

  final GroupExpenseRepository _repository;

  Future<void> call({
    required String groupId,
    required String expenseId,
  }) async {
    if (groupId.isEmpty || expenseId.isEmpty) {
      throw ArgumentError('The group expense reference is required.');
    }

    await _repository.deleteGroupExpense(
      groupId: groupId,
      expenseId: expenseId,
    );
  }
}
