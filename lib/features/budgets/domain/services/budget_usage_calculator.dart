// This calculator determines budget spending, remaining amounts and usage status.

import '../entities/budget_enums.dart';

class BudgetUsageResult {
  const BudgetUsageResult({
    required this.spentMinor,
    required this.limitMinor,
    required this.remainingMinor,
    required this.usagePercentage,
    required this.status,
  });

  final int spentMinor;
  final int limitMinor;
  final int remainingMinor;
  final double usagePercentage;
  final BudgetUsageStatus status;
}

abstract final class BudgetUsageCalculator {
  static BudgetUsageResult calculate({
    required int spentMinor,
    required int limitMinor,
    required int alertThresholdPercentage,
  }) {
    if (spentMinor < 0) {
      throw ArgumentError('The spending amount cannot be negative.');
    }

    if (limitMinor <= 0) {
      throw ArgumentError('The budget limit must be greater than zero.');
    }

    if (alertThresholdPercentage <= 0 || alertThresholdPercentage > 100) {
      throw ArgumentError('The alert threshold must be between 1 and 100.');
    }

    final usagePercentage = (spentMinor / limitMinor) * 100;
    final remainingMinor = limitMinor - spentMinor;

    final status = spentMinor > limitMinor
        ? BudgetUsageStatus.exceeded
        : usagePercentage >= alertThresholdPercentage
        ? BudgetUsageStatus.thresholdReached
        : BudgetUsageStatus.belowThreshold;

    return BudgetUsageResult(
      spentMinor: spentMinor,
      limitMinor: limitMinor,
      remainingMinor: remainingMinor,
      usagePercentage: usagePercentage,
      status: status,
    );
  }
}
