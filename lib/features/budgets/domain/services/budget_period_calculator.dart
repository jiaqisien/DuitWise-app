import '../entities/budget_enums.dart';

class BudgetPeriod {
  const BudgetPeriod({
    required this.startAt,
    required this.endAt,
  });

  final DateTime startAt;
  final DateTime endAt;
}

abstract final class BudgetPeriodCalculator {
  static BudgetPeriod calculate({
    required BudgetPeriodType periodType,
    required DateTime referenceDate,
    DateTime? customStartAt,
    DateTime? customEndAt,
  }) {
    return switch (periodType) {
      BudgetPeriodType.weekly => _calculateWeekly(referenceDate),
      BudgetPeriodType.monthly => _calculateMonthly(referenceDate),
      BudgetPeriodType.custom => _calculateCustom(
        customStartAt: customStartAt,
        customEndAt: customEndAt,
      ),
    };
  }

  static BudgetPeriod _calculateWeekly(DateTime referenceDate) {
    final selectedDate = _startOfDay(referenceDate);
    final startAt = selectedDate.subtract(
      Duration(days: selectedDate.weekday - DateTime.monday),
    );
    final endAt = _endOfDay(
      startAt.add(const Duration(days: 6)),
    );

    return BudgetPeriod(startAt: startAt, endAt: endAt);
  }

  static BudgetPeriod _calculateMonthly(DateTime referenceDate) {
    final startAt = DateTime(
      referenceDate.year,
      referenceDate.month,
    );
    final endAt = _endOfDay(
      DateTime(
        referenceDate.year,
        referenceDate.month + 1,
        0,
      ),
    );

    return BudgetPeriod(startAt: startAt, endAt: endAt);
  }

  static BudgetPeriod _calculateCustom({
    required DateTime? customStartAt,
    required DateTime? customEndAt,
  }) {
    if (customStartAt == null || customEndAt == null) {
      throw ArgumentError(
        'Custom budget start and end dates are required.',
      );
    }

    final startAt = _startOfDay(customStartAt);
    final endAt = _endOfDay(customEndAt);

    if (endAt.isBefore(startAt)) {
      throw ArgumentError(
        'The budget end date cannot be before its start date.',
      );
    }

    return BudgetPeriod(startAt: startAt, endAt: endAt);
  }

  static DateTime _startOfDay(DateTime date) {
    return DateTime(date.year, date.month, date.day);
  }

  static DateTime _endOfDay(DateTime date) {
    return DateTime(
      date.year,
      date.month,
      date.day,
      23,
      59,
      59,
      999,
      999,
    );
  }
}