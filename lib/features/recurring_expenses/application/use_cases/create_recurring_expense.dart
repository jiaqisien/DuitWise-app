import '../../domain/entities/recurring_expense.dart';
import '../../domain/repositories/recurring_expense_repository.dart';
import '../../domain/services/recurring_expense_validator.dart';

class CreateRecurringExpense {
  CreateRecurringExpense(this._repository);

  final RecurringExpenseRepository _repository;

  Future<String> call(RecurringExpense recurringExpense) {
    RecurringExpenseValidator.validate(recurringExpense);

    return _repository.createRecurringExpense(
      recurringExpense: recurringExpense,
    );
  }
}
