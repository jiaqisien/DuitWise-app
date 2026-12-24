// These providers match personal transactions to budgets and calculate their usage.

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../personal_transactions/application/personal_transaction_providers.dart';
import '../../personal_transactions/domain/entities/personal_transaction.dart';
import '../../personal_transactions/domain/entities/personal_transaction_enums.dart';
import '../domain/entities/budget.dart';
import '../domain/services/budget_usage_calculator.dart';

final budgetTransactionsProvider = Provider.autoDispose
    .family<AsyncValue<List<PersonalTransaction>>, Budget>((ref, budget) {
      final transactions = ref.watch(personalTransactionsProvider);

      return transactions.whenData((items) {
        final matchingExpenses =
            items.where((transaction) {
              final isExpense =
                  transaction.type == PersonalTransactionType.expense;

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
            }).toList()..sort(
              (first, second) => second.occurredAt.compareTo(first.occurredAt),
            );

        return List<PersonalTransaction>.unmodifiable(matchingExpenses);
      });
    });

final budgetUsageProvider = Provider.autoDispose
    .family<AsyncValue<BudgetUsageResult>, Budget>((ref, budget) {
      final matchingExpenses = ref.watch(budgetTransactionsProvider(budget));

      return matchingExpenses.whenData((items) {
        final spentMinor = items.fold<int>(0, (total, transaction) {
          return total + transaction.amount.minorUnits;
        });

        return BudgetUsageCalculator.calculate(
          spentMinor: spentMinor,
          limitMinor: budget.limit.minorUnits,
          alertThresholdPercentage: budget.alertThresholdPercentage,
        );
      });
    });
