import '../entities/recurring_expense.dart';

abstract interface class RecurringExpenseRepository {
  Stream<List<RecurringExpense>> watchRecurringExpenses({
    required String ownerId,
  });

  Future<RecurringExpense?> getRecurringExpense({
    required String ownerId,
    required String recurringExpenseId,
  });

  Future<String> createRecurringExpense({
    required RecurringExpense recurringExpense,
  });

  Future<void> updateRecurringExpense({
    required RecurringExpense recurringExpense,
  });

  Future<void> deleteRecurringExpense({
    required String ownerId,
    required String recurringExpenseId,
  });

  Future<void> setRecurringExpenseActive({
    required String ownerId,
    required String recurringExpenseId,
    required bool active,
  });
}
