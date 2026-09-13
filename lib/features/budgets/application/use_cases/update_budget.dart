import '../../domain/entities/budget.dart';
import '../../domain/repositories/budget_repository.dart';
import '../../domain/services/budget_validator.dart';

class UpdateBudget {
  UpdateBudget(this._repository);

  final BudgetRepository _repository;

  Future<void> call(Budget budget) {
    if (budget.id.trim().isEmpty) {
      throw ArgumentError('The budget ID is required.');
    }

    BudgetValidator.validate(budget);

    return _repository.updateBudget(budget: budget);
  }
}
