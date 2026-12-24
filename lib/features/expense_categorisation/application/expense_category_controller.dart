// This controller requests AI category suggestions and manages suggestion state.

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/entities/expense_category_suggestion.dart';
import 'expense_category_providers.dart';

final expenseCategoryControllerProvider =
    AsyncNotifierProvider<
      ExpenseCategoryController,
      ExpenseCategorySuggestion?
    >(ExpenseCategoryController.new);

class ExpenseCategoryController
    extends AsyncNotifier<ExpenseCategorySuggestion?> {
  @override
  FutureOr<ExpenseCategorySuggestion?> build() {
    return null;
  }

  Future<ExpenseCategorySuggestion?> suggestCategory({
    required int amountMinor,
    required String paymentMethod,
    required String note,
  }) async {
    state = const AsyncLoading();

    state = await AsyncValue.guard(() {
      return ref.read(suggestExpenseCategoryProvider)(
        amountMinor: amountMinor,
        paymentMethod: paymentMethod,
        note: note,
      );
    });

    return state.asData?.value;
  }

  void clearSuggestion() {
    state = const AsyncData(null);
  }
}
