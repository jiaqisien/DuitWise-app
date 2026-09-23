import '../entities/expense_category_suggestion.dart';

abstract interface class ExpenseCategoryRepository {
  Future<ExpenseCategorySuggestion> suggestCategory({
    required int amountMinor,
    required String paymentMethod,
    required String note,
  });
}
