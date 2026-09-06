import '../../domain/repositories/recurring_expense_repository.dart';
import '../../domain/services/recurring_schedule_calculator.dart';

class SetRecurringExpenseActive {
  SetRecurringExpenseActive(this._repository);

  final RecurringExpenseRepository _repository;

  Future<void> call({
    required String ownerId,
    required String recurringExpenseId,
    required bool active,
  }) async {
    if (ownerId.trim().isEmpty || recurringExpenseId.trim().isEmpty) {
      throw ArgumentError(
        'The owner ID and recurring-expense ID are required.',
      );
    }

    if (active) {
      final recurringExpense = await _repository.getRecurringExpense(
        ownerId: ownerId,
        recurringExpenseId: recurringExpenseId,
      );

      if (recurringExpense == null) {
        throw StateError('The recurring expense does not exist.');
      }

      if (RecurringScheduleCalculator.hasEnded(
        endDate: recurringExpense.endAt,
        referenceDate: DateTime.now(),
      )) {
        throw StateError('An ended recurring expense cannot be reactivated.');
      }
    }

    await _repository.setRecurringExpenseActive(
      ownerId: ownerId,
      recurringExpenseId: recurringExpenseId,
      active: active,
    );
  }
}
