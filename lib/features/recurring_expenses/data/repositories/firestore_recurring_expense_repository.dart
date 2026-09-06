import '../../domain/entities/recurring_expense.dart';
import '../../domain/repositories/recurring_expense_repository.dart';
import '../data_sources/firestore_recurring_expense_data_source.dart';

class FirestoreRecurringExpenseRepository
    implements RecurringExpenseRepository {
  FirestoreRecurringExpenseRepository(this._dataSource);

  final FirestoreRecurringExpenseDataSource _dataSource;

  @override
  Stream<List<RecurringExpense>> watchRecurringExpenses({
    required String ownerId,
  }) {
    return _dataSource.watchRecurringExpenses(ownerId: ownerId);
  }

  @override
  Future<RecurringExpense?> getRecurringExpense({
    required String ownerId,
    required String recurringExpenseId,
  }) {
    return _dataSource.getRecurringExpense(
      ownerId: ownerId,
      recurringExpenseId: recurringExpenseId,
    );
  }

  @override
  Future<String> createRecurringExpense({
    required RecurringExpense recurringExpense,
  }) {
    return _dataSource.createRecurringExpense(
      recurringExpense: recurringExpense,
    );
  }

  @override
  Future<void> updateRecurringExpense({
    required RecurringExpense recurringExpense,
  }) {
    return _dataSource.updateRecurringExpense(
      recurringExpense: recurringExpense,
    );
  }

  @override
  Future<void> deleteRecurringExpense({
    required String ownerId,
    required String recurringExpenseId,
  }) {
    return _dataSource.deleteRecurringExpense(
      ownerId: ownerId,
      recurringExpenseId: recurringExpenseId,
    );
  }

  @override
  Future<void> setRecurringExpenseActive({
    required String ownerId,
    required String recurringExpenseId,
    required bool active,
  }) {
    return _dataSource.setRecurringExpenseActive(
      ownerId: ownerId,
      recurringExpenseId: recurringExpenseId,
      active: active,
    );
  }
}
