import '../../domain/entities/expense_category_suggestion.dart';
import '../../domain/repositories/expense_category_repository.dart';

class SuggestExpenseCategory {
  const SuggestExpenseCategory(this._repository);

  final ExpenseCategoryRepository _repository;

  Future<ExpenseCategorySuggestion> call({
    required int amountMinor,
    required String paymentMethod,
    required String note,
  }) {
    return _repository.suggestCategory(
      amountMinor: amountMinor,
      paymentMethod: paymentMethod,
      note: note,
    );
  }
}
