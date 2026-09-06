import '../../domain/entities/recurring_expense.dart';
import '../../domain/repositories/recurring_expense_repository.dart';
import '../../domain/services/recurring_expense_validator.dart';

class UpdateRecurringExpense {
  UpdateRecurringExpense(this._repository);

  final RecurringExpenseRepository _repository;

  Future<void> call(RecurringExpense recurringExpense) {
    if (recurringExpense.id.trim().isEmpty) {
      throw ArgumentError('The recurring expense ID is required.');
    }

    RecurringExpenseValidator.validate(recurringExpense);

    return _repository.updateRecurringExpense(
      recurringExpense: recurringExpense,
    );
  }
}
