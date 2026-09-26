import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/data/firebase/firebase_providers.dart';
import '../data/data_sources/firebase_expense_category_data_source.dart';
import '../data/repositories/firebase_expense_category_repository.dart';
import '../domain/repositories/expense_category_repository.dart';
import 'use_cases/suggest_expense_category.dart';

final expenseCategoryDataSourceProvider =
    Provider<FirebaseExpenseCategoryDataSource>((ref) {
      return FirebaseExpenseCategoryDataSource(
        ref.watch(firebaseFunctionsProvider),
      );
    });

final expenseCategoryRepositoryProvider = Provider<ExpenseCategoryRepository>((
  ref,
) {
  return FirebaseExpenseCategoryRepository(
    ref.watch(expenseCategoryDataSourceProvider),
  );
});

final suggestExpenseCategoryProvider = Provider<SuggestExpenseCategory>((ref) {
  return SuggestExpenseCategory(ref.watch(expenseCategoryRepositoryProvider));
});
