import 'package:duitwise/features/recurring_expenses/domain/entities/recurring_expense_enums.dart';
import 'package:duitwise/features/recurring_expenses/domain/services/recurring_schedule_calculator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('RecurringScheduleCalculator', () {
    test('adds the daily interval to the due date', () {
      final result = RecurringScheduleCalculator.calculateNextDueDate(
        currentDueDate: DateTime(2026, 9, 5),
        frequency: RecurringFrequency.daily,
        interval: 3,
      );

      expect(result, DateTime(2026, 9, 8));
    });

    test('adds the weekly interval to the due date', () {
      final result = RecurringScheduleCalculator.calculateNextDueDate(
        currentDueDate: DateTime(2026, 9, 5),
        frequency: RecurringFrequency.weekly,
        interval: 2,
      );

      expect(result, DateTime(2026, 9, 19));
    });

    test('uses the last valid day for a shorter month', () {
      final result = RecurringScheduleCalculator.calculateNextDueDate(
        currentDueDate: DateTime(2027, 1, 31),
        frequency: RecurringFrequency.monthly,
        interval: 1,
      );

      expect(result, DateTime(2027, 2, 28));
    });

    test('handles February in a leap year', () {
      final result = RecurringScheduleCalculator.calculateNextDueDate(
        currentDueDate: DateTime(2028, 1, 31),
        frequency: RecurringFrequency.monthly,
        interval: 1,
      );

      expect(result, DateTime(2028, 2, 29));
    });

    test('calculates the reminder date before the due date', () {
      final result = RecurringScheduleCalculator.calculateReminderDate(
        dueDate: DateTime(2026, 9, 15),
        reminderDaysBefore: 3,
      );

      expect(result, DateTime(2026, 9, 12));
    });

    test('does not mark a schedule ended on its end date', () {
      final result = RecurringScheduleCalculator.hasEnded(
        endDate: DateTime(2026, 9, 15),
        referenceDate: DateTime(2026, 9, 15),
      );

      expect(result, isFalse);
    });

    test('marks a schedule ended after its end date', () {
      final result = RecurringScheduleCalculator.hasEnded(
        endDate: DateTime(2026, 9, 15),
        referenceDate: DateTime(2026, 9, 16),
      );

      expect(result, isTrue);
    });

    test('rejects an interval below one', () {
      expect(
        () => RecurringScheduleCalculator.calculateNextDueDate(
          currentDueDate: DateTime(2026, 9, 5),
          frequency: RecurringFrequency.monthly,
          interval: 0,
        ),
        throwsArgumentError,
      );
    });
  });
}
