import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../personal_transactions/application/personal_transaction_providers.dart';
import '../../personal_transactions/domain/entities/personal_transaction_enums.dart';
import '../domain/entities/budget.dart';
import '../domain/services/budget_usage_calculator.dart';

final budgetUsageProvider = Provider.autoDispose
    .family<AsyncValue<BudgetUsageResult>, Budget>((ref, budget) {
      final transactions = ref.watch(personalTransactionsProvider);

      return transactions.whenData((items) {
        final matchingExpenses = items.where((transaction) {
          final isExpense = transaction.type == PersonalTransactionType.expense;

          final isConfirmed =
              transaction.status == PersonalTransactionStatus.confirmed;

          final isWithinBudgetPeriod =
              !transaction.occurredAt.isBefore(budget.startAt) &&
              !transaction.occurredAt.isAfter(budget.endAt);

          final matchesCategory =
              budget.categoryId == null ||
              transaction.categoryId == budget.categoryId;

          return isExpense &&
              isConfirmed &&
              isWithinBudgetPeriod &&
              matchesCategory;
        });

        final spentMinor = matchingExpenses.fold<int>(0, (total, transaction) {
          return total + transaction.amount.minorUnits;
        });

        return BudgetUsageCalculator.calculate(
          spentMinor: spentMinor,
          limitMinor: budget.limit.minorUnits,
          alertThresholdPercentage: budget.alertThresholdPercentage,
        );
      });
    });
