import '../../domain/entities/budget_enums.dart';

extension BudgetPeriodTypeDisplay on BudgetPeriodType {
  String get label {
    return switch (this) {
      BudgetPeriodType.weekly => 'Weekly',
      BudgetPeriodType.monthly => 'Monthly',
      BudgetPeriodType.custom => 'Custom period',
    };
  }
}

extension BudgetUsageStatusDisplay on BudgetUsageStatus {
  String get label {
    return switch (this) {
      BudgetUsageStatus.belowThreshold => 'Within budget',
      BudgetUsageStatus.thresholdReached => 'Alert threshold reached',
      BudgetUsageStatus.exceeded => 'Budget exceeded',
    };
  }
}
