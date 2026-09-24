import '../../../personal_transactions/domain/entities/personal_transaction_enums.dart';
import '../../../personal_transactions/domain/entities/transaction_category.dart';
import '../../domain/entities/expense_category_suggestion.dart';
import '../../domain/repositories/expense_category_repository.dart';
import '../data_sources/firebase_expense_category_data_source.dart';

class FirebaseExpenseCategoryRepository implements ExpenseCategoryRepository {
  FirebaseExpenseCategoryRepository(this._dataSource);

  final FirebaseExpenseCategoryDataSource _dataSource;

  @override
  Future<ExpenseCategorySuggestion> suggestCategory({
    required int amountMinor,
    required String paymentMethod,
    required String note,
  }) async {
    final model = await _dataSource.suggestCategory(
      amountMinor: amountMinor,
      paymentMethod: paymentMethod,
      note: note,
    );

    final suggestion = model.toDomain();

    final isSupportedCategory = PredefinedTransactionCategories.isValid(
      categoryId: suggestion.categoryId,
      type: PersonalTransactionType.expense,
    );

    if (!isSupportedCategory) {
      throw const FormatException('The suggested category is not supported.');
    }

    return suggestion;
  }
}
