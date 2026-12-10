import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/data/firebase/firebase_providers.dart';
import '../data/data_sources/firebase_group_notification_data_source.dart';
import '../data/data_sources/firestore_group_expense_data_source.dart';
import '../data/repositories/firestore_group_expense_repository.dart';
import '../domain/entities/group_expense.dart';
import '../domain/entities/group_expense_allocation.dart';
import '../domain/entities/group_expense_item.dart';
import '../domain/repositories/group_expense_repository.dart';
import '../domain/services/equal_group_expense_split_calculator.dart';
import '../domain/services/unequal_group_expense_split_calculator.dart';
import '../domain/services/line_item_group_expense_split_calculator.dart';
import 'use_cases/create_group_expense.dart';
import 'use_cases/record_group_expense_settlement.dart';
import 'use_cases/update_group_expense.dart';
import 'use_cases/delete_group_expense.dart';

typedef GroupExpenseReference = ({String groupId, String expenseId});

final groupNotificationDataSourceProvider =
    Provider<FirebaseGroupNotificationDataSource>((ref) {
      return FirebaseGroupNotificationDataSource(
        ref.watch(firebaseFunctionsProvider),
      );
    });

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

final unequalGroupExpenseSplitCalculatorProvider =
    Provider<UnequalGroupExpenseSplitCalculator>((ref) {
      return const UnequalGroupExpenseSplitCalculator();
    });

final lineItemGroupExpenseSplitCalculatorProvider =
    Provider<LineItemGroupExpenseSplitCalculator>((ref) {
      return const LineItemGroupExpenseSplitCalculator();
    });

final createGroupExpenseProvider = Provider<CreateGroupExpense>((ref) {
  return CreateGroupExpense(ref.watch(groupExpenseRepositoryProvider));
});

final updateGroupExpenseProvider = Provider<UpdateGroupExpense>((ref) {
  return UpdateGroupExpense(ref.watch(groupExpenseRepositoryProvider));
});

final deleteGroupExpenseProvider = Provider<DeleteGroupExpense>((ref) {
  return DeleteGroupExpense(ref.watch(groupExpenseRepositoryProvider));
});

final recordGroupExpenseSettlementProvider =
    Provider<RecordGroupExpenseSettlement>((ref) {
      return RecordGroupExpenseSettlement(
        ref.watch(groupExpenseRepositoryProvider),
      );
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
