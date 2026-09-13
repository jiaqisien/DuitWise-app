import '../../domain/entities/budget.dart';
import '../../domain/repositories/budget_repository.dart';

class WatchBudgets {
  WatchBudgets(this._repository);

  final BudgetRepository _repository;

  Stream<List<Budget>> call({required String ownerId}) {
    if (ownerId.trim().isEmpty) {
      throw ArgumentError('The budget owner is required.');
    }

    return _repository.watchBudgets(ownerId: ownerId);
  }
}
