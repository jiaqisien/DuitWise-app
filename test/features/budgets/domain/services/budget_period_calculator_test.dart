import 'package:duitwise/features/budgets/domain/entities/budget_enums.dart';
import 'package:duitwise/features/budgets/domain/services/budget_period_calculator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('BudgetPeriodCalculator', () {
    test('calculates a Monday-to-Sunday weekly period', () {
      final period = BudgetPeriodCalculator.calculate(
        periodType: BudgetPeriodType.weekly,
        referenceDate: DateTime(2026, 9, 9),
      );

      expect(period.startAt, DateTime(2026, 9, 7));
      expect(period.endAt.year, 2026);
      expect(period.endAt.month, 9);
      expect(period.endAt.day, 13);
      expect(period.endAt.hour, 23);
    });

    test('calculates the full selected month', () {
      final period = BudgetPeriodCalculator.calculate(
        periodType: BudgetPeriodType.monthly,
        referenceDate: DateTime(2026, 9, 15),
      );

      expect(period.startAt, DateTime(2026, 9, 1));
      expect(period.endAt.year, 2026);
      expect(period.endAt.month, 9);
      expect(period.endAt.day, 30);
      expect(period.endAt.hour, 23);
    });

    test('uses the selected custom period', () {
      final period = BudgetPeriodCalculator.calculate(
        periodType: BudgetPeriodType.custom,
        referenceDate: DateTime(2026, 9, 1),
        customStartAt: DateTime(2026, 9, 5),
        customEndAt: DateTime(2026, 9, 20),
      );

      expect(period.startAt, DateTime(2026, 9, 5));
      expect(period.endAt.day, 20);
      expect(period.endAt.hour, 23);
    });

    test('rejects a custom end date before its start date', () {
      expect(
        () => BudgetPeriodCalculator.calculate(
          periodType: BudgetPeriodType.custom,
          referenceDate: DateTime(2026, 9, 1),
          customStartAt: DateTime(2026, 9, 20),
          customEndAt: DateTime(2026, 9, 5),
        ),
        throwsArgumentError,
      );
    });
  });
}
