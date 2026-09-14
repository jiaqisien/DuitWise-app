import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/data/firebase/firebase_providers.dart';
import '../../authentication/application/authentication_providers.dart';
import '../data/data_sources/firestore_budget_data_source.dart';
import '../data/repositories/firestore_budget_repository.dart';
import '../domain/entities/budget.dart';
import '../domain/repositories/budget_repository.dart';
import 'use_cases/create_budget.dart';
import 'use_cases/delete_budget.dart';
import 'use_cases/get_budget.dart';
import 'use_cases/set_budget_active.dart';
import 'use_cases/update_budget.dart';
import 'use_cases/watch_budgets.dart';

final budgetDataSourceProvider = Provider<FirestoreBudgetDataSource>((ref) {
  return FirestoreBudgetDataSource(ref.watch(firebaseFirestoreProvider));
});

final budgetRepositoryProvider = Provider<BudgetRepository>((ref) {
  return FirestoreBudgetRepository(ref.watch(budgetDataSourceProvider));
});

final createBudgetProvider = Provider<CreateBudget>((ref) {
  return CreateBudget(ref.watch(budgetRepositoryProvider));
});

final watchBudgetsProvider = Provider<WatchBudgets>((ref) {
  return WatchBudgets(ref.watch(budgetRepositoryProvider));
});

final getBudgetProvider = Provider<GetBudget>((ref) {
  return GetBudget(ref.watch(budgetRepositoryProvider));
});

final updateBudgetProvider = Provider<UpdateBudget>((ref) {
  return UpdateBudget(ref.watch(budgetRepositoryProvider));
});

final deleteBudgetProvider = Provider<DeleteBudget>((ref) {
  return DeleteBudget(ref.watch(budgetRepositoryProvider));
});

final setBudgetActiveProvider = Provider<SetBudgetActive>((ref) {
  return SetBudgetActive(ref.watch(budgetRepositoryProvider));
});

final budgetsProvider = StreamProvider.autoDispose<List<Budget>>((ref) {
  final authenticationState = ref.watch(authenticationStateProvider);
  final authenticatedUser = authenticationState.value;

  if (authenticatedUser == null) {
    return const Stream<List<Budget>>.empty();
  }

  return ref.watch(watchBudgetsProvider)(ownerId: authenticatedUser.uid);
});
