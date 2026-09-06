import '../../domain/repositories/recurring_expense_repository.dart';

class DeleteRecurringExpense {
  DeleteRecurringExpense(this._repository);

  final RecurringExpenseRepository _repository;

  Future<void> call({
    required String ownerId,
    required String recurringExpenseId,
  }) {
    if (ownerId.trim().isEmpty || recurringExpenseId.trim().isEmpty) {
      throw ArgumentError(
        'The owner ID and recurring expense ID are required.',
      );
    }

    return _repository.deleteRecurringExpense(
      ownerId: ownerId,
      recurringExpenseId: recurringExpenseId,
    );
  }
}
