import '../../domain/entities/recurring_expense.dart';
import '../../domain/repositories/recurring_expense_repository.dart';

class WatchRecurringExpenses {
  WatchRecurringExpenses(this._repository);

  final RecurringExpenseRepository _repository;

  Stream<List<RecurringExpense>> call({required String ownerId}) {
    if (ownerId.trim().isEmpty) {
      throw ArgumentError('The recurring-expense owner is required.');
    }

    return _repository.watchRecurringExpenses(ownerId: ownerId);
  }
}
