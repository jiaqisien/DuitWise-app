import '../../domain/entities/budget.dart';
import '../../domain/repositories/budget_repository.dart';

class GetBudget {
  GetBudget(this._repository);

  final BudgetRepository _repository;

  Future<Budget?> call({required String ownerId, required String budgetId}) {
    if (ownerId.trim().isEmpty || budgetId.trim().isEmpty) {
      throw ArgumentError('The owner ID and budget ID are required.');
    }

    return _repository.getBudget(ownerId: ownerId, budgetId: budgetId);
  }
}
