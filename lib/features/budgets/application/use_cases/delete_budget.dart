import '../../domain/repositories/budget_repository.dart';

class DeleteBudget {
  DeleteBudget(this._repository);

  final BudgetRepository _repository;

  Future<void> call({required String ownerId, required String budgetId}) {
    if (ownerId.trim().isEmpty || budgetId.trim().isEmpty) {
      throw ArgumentError('The owner ID and budget ID are required.');
    }

    return _repository.deleteBudget(ownerId: ownerId, budgetId: budgetId);
  }
}
