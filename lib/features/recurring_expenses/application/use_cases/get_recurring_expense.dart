import '../../domain/entities/recurring_expense.dart';
import '../../domain/repositories/recurring_expense_repository.dart';

class GetRecurringExpense {
  GetRecurringExpense(this._repository);

  final RecurringExpenseRepository _repository;

  Future<RecurringExpense?> call({
    required String ownerId,
    required String recurringExpenseId,
  }) {
    if (ownerId.trim().isEmpty || recurringExpenseId.trim().isEmpty) {
      throw ArgumentError(
        'The owner ID and recurring expense ID are required.',
      );
    }

    return _repository.getRecurringExpense(
      ownerId: ownerId,
      recurringExpenseId: recurringExpenseId,
    );
  }
}
