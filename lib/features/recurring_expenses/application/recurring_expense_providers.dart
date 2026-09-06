import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/data/firebase/firebase_providers.dart';
import '../../authentication/application/authentication_providers.dart';
import '../data/data_sources/firestore_recurring_expense_data_source.dart';
import '../data/repositories/firestore_recurring_expense_repository.dart';
import '../domain/entities/recurring_expense.dart';
import '../domain/repositories/recurring_expense_repository.dart';
import 'use_cases/create_recurring_expense.dart';
import 'use_cases/delete_recurring_expense.dart';
import 'use_cases/get_recurring_expense.dart';
import 'use_cases/set_recurring_expense_active.dart';
import 'use_cases/update_recurring_expense.dart';
import 'use_cases/watch_recurring_expenses.dart';

final recurringExpenseDataSourceProvider =
    Provider<FirestoreRecurringExpenseDataSource>((ref) {
      return FirestoreRecurringExpenseDataSource(
        ref.watch(firebaseFirestoreProvider),
      );
    });

final recurringExpenseRepositoryProvider = Provider<RecurringExpenseRepository>(
  (ref) {
    return FirestoreRecurringExpenseRepository(
      ref.watch(recurringExpenseDataSourceProvider),
    );
  },
);

final createRecurringExpenseProvider = Provider<CreateRecurringExpense>((ref) {
  return CreateRecurringExpense(ref.watch(recurringExpenseRepositoryProvider));
});

final watchRecurringExpensesProvider = Provider<WatchRecurringExpenses>((ref) {
  return WatchRecurringExpenses(ref.watch(recurringExpenseRepositoryProvider));
});

final getRecurringExpenseProvider = Provider<GetRecurringExpense>((ref) {
  return GetRecurringExpense(ref.watch(recurringExpenseRepositoryProvider));
});

final updateRecurringExpenseProvider = Provider<UpdateRecurringExpense>((ref) {
  return UpdateRecurringExpense(ref.watch(recurringExpenseRepositoryProvider));
});

final deleteRecurringExpenseProvider = Provider<DeleteRecurringExpense>((ref) {
  return DeleteRecurringExpense(ref.watch(recurringExpenseRepositoryProvider));
});

final setRecurringExpenseActiveProvider = Provider<SetRecurringExpenseActive>((
  ref,
) {
  return SetRecurringExpenseActive(
    ref.watch(recurringExpenseRepositoryProvider),
  );
});

final recurringExpensesProvider =
    StreamProvider.autoDispose<List<RecurringExpense>>((ref) {
      final authenticationState = ref.watch(authenticationStateProvider);
      final authenticatedUser = authenticationState.value;

      if (authenticatedUser == null) {
        return const Stream<List<RecurringExpense>>.empty();
      }

      return ref.watch(watchRecurringExpensesProvider)(
        ownerId: authenticatedUser.uid,
      );
    });
