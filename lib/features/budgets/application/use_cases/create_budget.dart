import '../../domain/entities/budget.dart';
import '../../domain/repositories/budget_repository.dart';
import '../../domain/services/budget_validator.dart';

class CreateBudget {
  CreateBudget(this._repository);

  final BudgetRepository _repository;

  Future<String> call(Budget budget) {
    BudgetValidator.validate(budget);

    return _repository.createBudget(budget: budget);
  }
}
