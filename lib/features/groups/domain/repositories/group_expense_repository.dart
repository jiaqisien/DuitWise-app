import '../entities/group_expense.dart';
import '../entities/group_expense_allocation.dart';
import '../entities/group_expense_item.dart';
import '../entities/group_expense_settlement.dart';

abstract interface class GroupExpenseRepository {
  Stream<List<GroupExpense>> watchGroupExpenses({required String groupId});

  Future<GroupExpense?> getGroupExpense({
    required String groupId,
    required String expenseId,
  });

  Future<List<GroupExpenseItem>> getGroupExpenseItems({
    required String groupId,
    required String expenseId,
  });

  Future<List<GroupExpenseAllocation>> getGroupExpenseAllocations({
    required String groupId,
    required String expenseId,
  });

  Future<String> createGroupExpense({
    required GroupExpense expense,
    required List<GroupExpenseAllocation> allocations,
    required List<GroupExpenseItem> items,
  });

  Future<void> updateGroupExpense({
    required GroupExpense expense,
    required List<GroupExpenseAllocation> allocations,
    required List<GroupExpenseItem> items,
  });

  Future<void> deleteGroupExpense({
    required String groupId,
    required String expenseId,
  });

  Future<void> recordSettlement({required GroupExpenseSettlement settlement});
}
