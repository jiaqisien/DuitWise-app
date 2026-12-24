// This calculator determines recurring due dates, reminder dates and end status.

import 'dart:math';

import '../entities/recurring_expense_enums.dart';

abstract final class RecurringScheduleCalculator {
  static DateTime calculateNextDueDate({
    required DateTime currentDueDate,
    required RecurringFrequency frequency,
    required int interval,
  }) {
    if (interval < 1) {
      throw ArgumentError('The recurring interval must be at least one.');
    }

    return switch (frequency) {
      RecurringFrequency.daily => currentDueDate.add(Duration(days: interval)),
      RecurringFrequency.weekly => currentDueDate.add(
        Duration(days: 7 * interval),
      ),
      RecurringFrequency.monthly => _addMonths(currentDueDate, interval),
      RecurringFrequency.yearly => _addMonths(currentDueDate, 12 * interval),
    };
  }

  static DateTime calculateReminderDate({
    required DateTime dueDate,
    required int reminderDaysBefore,
  }) {
    if (reminderDaysBefore < 0) {
      throw ArgumentError('The reminder days cannot be negative.');
    }

    return dueDate.subtract(Duration(days: reminderDaysBefore));
  }

  static bool hasEnded({
    required DateTime? endDate,
    required DateTime referenceDate,
  }) {
    if (endDate == null) {
      return false;
    }

    final normalisedEndDate = DateTime(
      endDate.year,
      endDate.month,
      endDate.day,
    );
    final normalisedReferenceDate = DateTime(
      referenceDate.year,
      referenceDate.month,
      referenceDate.day,
    );

    return normalisedReferenceDate.isAfter(normalisedEndDate);
  }

  static DateTime _addMonths(DateTime date, int months) {
    final totalMonths = (date.year * 12) + (date.month - 1) + months;
    final targetYear = totalMonths ~/ 12;
    final targetMonth = (totalMonths % 12) + 1;
    final lastDayOfTargetMonth = DateTime(targetYear, targetMonth + 1, 0).day;
    final targetDay = min(date.day, lastDayOfTargetMonth);

    return DateTime(
      targetYear,
      targetMonth,
      targetDay,
      date.hour,
      date.minute,
      date.second,
      date.millisecond,
      date.microsecond,
    );
  }
}
