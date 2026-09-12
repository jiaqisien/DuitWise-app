import '../../domain/entities/budget.dart';
import '../../domain/repositories/budget_repository.dart';
import '../data_sources/firestore_budget_data_source.dart';

class FirestoreBudgetRepository implements BudgetRepository {
  FirestoreBudgetRepository(this._dataSource);

  final FirestoreBudgetDataSource _dataSource;

  @override
  Stream<List<Budget>> watchBudgets({required String ownerId}) {
    return _dataSource.watchBudgets(ownerId: ownerId);
  }

  @override
  Future<Budget?> getBudget({
    required String ownerId,
    required String budgetId,
  }) {
    return _dataSource.getBudget(ownerId: ownerId, budgetId: budgetId);
  }

  @override
  Future<String> createBudget({required Budget budget}) {
    return _dataSource.createBudget(budget: budget);
  }

  @override
  Future<void> updateBudget({required Budget budget}) {
    return _dataSource.updateBudget(budget: budget);
  }

  @override
  Future<void> deleteBudget({
    required String ownerId,
    required String budgetId,
  }) {
    return _dataSource.deleteBudget(ownerId: ownerId, budgetId: budgetId);
  }

  @override
  Future<void> setBudgetActive({
    required String ownerId,
    required String budgetId,
    required bool active,
  }) {
    return _dataSource.setBudgetActive(
      ownerId: ownerId,
      budgetId: budgetId,
      active: active,
    );
  }
}
