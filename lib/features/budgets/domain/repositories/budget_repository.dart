import '../entities/budget.dart';

abstract interface class BudgetRepository {
  Stream<List<Budget>> watchBudgets({required String ownerId});

  Future<Budget?> getBudget({
    required String ownerId,
    required String budgetId,
  });

  Future<String> createBudget({required Budget budget});

  Future<void> updateBudget({required Budget budget});

  Future<void> deleteBudget({
    required String ownerId,
    required String budgetId,
  });

  Future<void> setBudgetActive({
    required String ownerId,
    required String budgetId,
    required bool active,
  });
}
