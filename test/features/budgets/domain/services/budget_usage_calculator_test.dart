import 'package:duitwise/features/budgets/domain/entities/budget_enums.dart';
import 'package:duitwise/features/budgets/domain/services/budget_usage_calculator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('BudgetUsageCalculator', () {
    test('reports spending below the alert threshold', () {
      final result = BudgetUsageCalculator.calculate(
        spentMinor: 4000,
        limitMinor: 10000,
        alertThresholdPercentage: 80,
      );

      expect(result.usagePercentage, 40);
      expect(result.remainingMinor, 6000);
      expect(result.status, BudgetUsageStatus.belowThreshold);
    });

    test('reports when the alert threshold is reached', () {
      final result = BudgetUsageCalculator.calculate(
        spentMinor: 8000,
        limitMinor: 10000,
        alertThresholdPercentage: 80,
      );

      expect(result.usagePercentage, 80);
      expect(result.remainingMinor, 2000);
      expect(result.status, BudgetUsageStatus.thresholdReached);
    });

    test('reports when the budget limit is exceeded', () {
      final result = BudgetUsageCalculator.calculate(
        spentMinor: 12000,
        limitMinor: 10000,
        alertThresholdPercentage: 80,
      );

      expect(result.usagePercentage, 120);
      expect(result.remainingMinor, -2000);
      expect(result.status, BudgetUsageStatus.exceeded);
    });

    test('treats spending equal to the limit as threshold reached', () {
      final result = BudgetUsageCalculator.calculate(
        spentMinor: 10000,
        limitMinor: 10000,
        alertThresholdPercentage: 80,
      );

      expect(result.usagePercentage, 100);
      expect(result.remainingMinor, 0);
      expect(result.status, BudgetUsageStatus.thresholdReached);
    });

    test('rejects a budget limit of zero', () {
      expect(
        () => BudgetUsageCalculator.calculate(
          spentMinor: 0,
          limitMinor: 0,
          alertThresholdPercentage: 80,
        ),
        throwsArgumentError,
      );
    });
  });
}
