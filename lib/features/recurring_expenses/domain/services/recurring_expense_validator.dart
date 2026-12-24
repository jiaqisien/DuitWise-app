// This validator checks recurring expense details and schedule settings.

import '../../../personal_transactions/domain/entities/personal_transaction_enums.dart';
import '../../../personal_transactions/domain/entities/transaction_category.dart';
import '../entities/recurring_expense.dart';

abstract final class RecurringExpenseValidator {
  static void validate(RecurringExpense recurringExpense) {
    if (recurringExpense.ownerId.trim().isEmpty) {
      throw ArgumentError('The recurring-expense owner is required.');
    }

    final title = recurringExpense.title.trim();

    if (title.isEmpty) {
      throw ArgumentError('The recurring-expense title is required.');
    }

    if (title.length > 100) {
      throw ArgumentError(
        'The recurring-expense title cannot exceed 100 characters.',
      );
    }

    if (recurringExpense.amount.minorUnits <= 0) {
      throw ArgumentError(
        'The recurring-expense amount must be greater than zero.',
      );
    }

    if (recurringExpense.amount.currency != 'MYR') {
      throw ArgumentError('The recurring-expense currency must be MYR.');
    }

    if (!PredefinedTransactionCategories.isValid(
      categoryId: recurringExpense.categoryId,
      type: PersonalTransactionType.expense,
    )) {
      throw ArgumentError('A valid expense category is required.');
    }

    if (recurringExpense.interval < 1) {
      throw ArgumentError('The recurring interval must be at least one.');
    }

    if (recurringExpense.reminderDaysBefore < 0) {
      throw ArgumentError('The reminder days cannot be negative.');
    }

    final endDate = recurringExpense.endAt;

    if (endDate != null &&
        _dateOnly(endDate).isBefore(_dateOnly(recurringExpense.nextDueAt))) {
      throw ArgumentError('The end date cannot be before the next due date.');
    }
  }

  static DateTime _dateOnly(DateTime date) {
    return DateTime(date.year, date.month, date.day);
  }
}
