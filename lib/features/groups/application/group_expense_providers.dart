import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/data/firebase/firebase_providers.dart';
import '../data/data_sources/firestore_group_expense_data_source.dart';
import '../data/repositories/firestore_group_expense_repository.dart';
import '../domain/entities/group_expense.dart';
import '../domain/entities/group_expense_allocation.dart';
import '../domain/entities/group_expense_item.dart';
import '../domain/repositories/group_expense_repository.dart';
import '../domain/services/equal_group_expense_split_calculator.dart';
import 'use_cases/create_group_expense.dart';

typedef GroupExpenseReference = ({String groupId, String expenseId});

final groupExpenseDataSourceProvider =
    Provider<FirestoreGroupExpenseDataSource>((ref) {
      return FirestoreGroupExpenseDataSource(
        ref.watch(firebaseFirestoreProvider),
      );
    });

final groupExpenseRepositoryProvider = Provider<GroupExpenseRepository>((ref) {
  return FirestoreGroupExpenseRepository(
    ref.watch(groupExpenseDataSourceProvider),
  );
});

final equalGroupExpenseSplitCalculatorProvider =
    Provider<EqualGroupExpenseSplitCalculator>((ref) {
      return const EqualGroupExpenseSplitCalculator();
    });

final createGroupExpenseProvider = Provider<CreateGroupExpense>((ref) {
  return CreateGroupExpense(ref.watch(groupExpenseRepositoryProvider));
});

final groupExpensesProvider = StreamProvider.autoDispose
    .family<List<GroupExpense>, String>((ref, groupId) {
      return ref
          .watch(groupExpenseRepositoryProvider)
          .watchGroupExpenses(groupId: groupId);
    });

final groupExpenseProvider = FutureProvider.autoDispose
    .family<GroupExpense?, GroupExpenseReference>((ref, reference) {
      return ref
          .watch(groupExpenseRepositoryProvider)
          .getGroupExpense(
            groupId: reference.groupId,
            expenseId: reference.expenseId,
          );
    });

final groupExpenseItemsProvider = FutureProvider.autoDispose
    .family<List<GroupExpenseItem>, GroupExpenseReference>((ref, reference) {
      return ref
          .watch(groupExpenseRepositoryProvider)
          .getGroupExpenseItems(
            groupId: reference.groupId,
            expenseId: reference.expenseId,
          );
    });

final groupExpenseAllocationsProvider = FutureProvider.autoDispose
    .family<List<GroupExpenseAllocation>, GroupExpenseReference>((
      ref,
      reference,
    ) {
      return ref
          .watch(groupExpenseRepositoryProvider)
          .getGroupExpenseAllocations(
            groupId: reference.groupId,
            expenseId: reference.expenseId,
          );
    });
