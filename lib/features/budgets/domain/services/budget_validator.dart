// This validator checks budget fields before a budget is saved.

import '../../../personal_transactions/domain/entities/personal_transaction_enums.dart';
import '../../../personal_transactions/domain/entities/transaction_category.dart';
import '../entities/budget.dart';

abstract final class BudgetValidator {
  static void validate(Budget budget) {
    if (budget.ownerId.trim().isEmpty) {
      throw ArgumentError('The budget owner is required.');
    }

    final name = budget.name.trim();

    if (name.isEmpty) {
      throw ArgumentError('The budget name is required.');
    }

    if (name.length > 100) {
      throw ArgumentError('The budget name cannot exceed 100 characters.');
    }

    if (budget.limit.minorUnits <= 0) {
      throw ArgumentError('The budget limit must be greater than zero.');
    }

    if (budget.limit.currency != 'MYR') {
      throw ArgumentError('The budget currency must be MYR.');
    }

    final categoryId = budget.categoryId;

    if (categoryId != null &&
        !PredefinedTransactionCategories.isValid(
          categoryId: categoryId,
          type: PersonalTransactionType.expense,
        )) {
      throw ArgumentError('The selected budget category is invalid.');
    }

    if (budget.endAt.isBefore(budget.startAt)) {
      throw ArgumentError(
        'The budget end date cannot be before its start date.',
      );
    }

    if (budget.alertThresholdPercentage < 1 ||
        budget.alertThresholdPercentage > 100) {
      throw ArgumentError('The alert threshold must be between 1 and 100.');
    }
  }
}
