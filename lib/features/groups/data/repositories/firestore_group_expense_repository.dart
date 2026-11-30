import '../../domain/entities/group_expense.dart';
import '../../domain/entities/group_expense_allocation.dart';
import '../../domain/entities/group_expense_item.dart';
import '../../domain/repositories/group_expense_repository.dart';
import '../../domain/entities/group_expense_settlement.dart';
import '../data_sources/firestore_group_expense_data_source.dart';

class FirestoreGroupExpenseRepository implements GroupExpenseRepository {
  FirestoreGroupExpenseRepository(this._dataSource);

  final FirestoreGroupExpenseDataSource _dataSource;

  @override
  Stream<List<GroupExpense>> watchGroupExpenses({required String groupId}) {
    return _dataSource.watchGroupExpenses(groupId: groupId);
  }

  @override
  Future<GroupExpense?> getGroupExpense({
    required String groupId,
    required String expenseId,
  }) {
    return _dataSource.getGroupExpense(groupId: groupId, expenseId: expenseId);
  }

  @override
  Future<List<GroupExpenseItem>> getGroupExpenseItems({
    required String groupId,
    required String expenseId,
  }) {
    return _dataSource.getGroupExpenseItems(
      groupId: groupId,
      expenseId: expenseId,
    );
  }

  @override
  Future<List<GroupExpenseAllocation>> getGroupExpenseAllocations({
    required String groupId,
    required String expenseId,
  }) {
    return _dataSource.getGroupExpenseAllocations(
      groupId: groupId,
      expenseId: expenseId,
    );
  }

  @override
  Future<String> createGroupExpense({
    required GroupExpense expense,
    required List<GroupExpenseAllocation> allocations,
    required List<GroupExpenseItem> items,
  }) {
    return _dataSource.createGroupExpense(
      expense: expense,
      allocations: allocations,
      items: items,
    );
  }

  @override
  Future<void> updateGroupExpense({
    required GroupExpense expense,
    required List<GroupExpenseAllocation> allocations,
    required List<GroupExpenseItem> items,
  }) {
    return _dataSource.updateGroupExpense(
      expense: expense,
      allocations: allocations,
      items: items,
    );
  }

  @override
  Future<void> deleteGroupExpense({
    required String groupId,
    required String expenseId,
  }) {
    return _dataSource.deleteGroupExpense(
      groupId: groupId,
      expenseId: expenseId,
    );
  }

  @override
  Future<void> recordSettlement({required GroupExpenseSettlement settlement}) {
    return _dataSource.recordSettlement(settlement: settlement);
  }
}
