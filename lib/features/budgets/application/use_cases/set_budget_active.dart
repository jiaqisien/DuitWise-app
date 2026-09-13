import '../../domain/repositories/budget_repository.dart';

class SetBudgetActive {
  SetBudgetActive(this._repository);

  final BudgetRepository _repository;

  Future<void> call({
    required String ownerId,
    required String budgetId,
    required bool active,
  }) {
    if (ownerId.trim().isEmpty || budgetId.trim().isEmpty) {
      throw ArgumentError('The owner ID and budget ID are required.');
    }

    return _repository.setBudgetActive(
      ownerId: ownerId,
      budgetId: budgetId,
      active: active,
    );
  }
}
