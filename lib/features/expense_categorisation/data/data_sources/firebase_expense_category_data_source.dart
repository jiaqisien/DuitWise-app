// This data source calls the backend to request an expense category suggestion.

import 'package:cloud_functions/cloud_functions.dart';

import '../models/expense_category_suggestion_model.dart';

class FirebaseExpenseCategoryDataSource {
  FirebaseExpenseCategoryDataSource(this._functions);

  final FirebaseFunctions _functions;

  Future<ExpenseCategorySuggestionModel> suggestCategory({
    required int amountMinor,
    required String paymentMethod,
    required String note,
  }) async {
    final callable = _functions.httpsCallable(
      'suggestExpenseCategory',
      options: HttpsCallableOptions(timeout: const Duration(seconds: 30)),
    );

    final result = await callable.call<Map<String, dynamic>>({
      'amountMinor': amountMinor,
      'paymentMethod': paymentMethod,
      'note': note,
    });

    return ExpenseCategorySuggestionModel.fromMap(result.data);
  }
}
