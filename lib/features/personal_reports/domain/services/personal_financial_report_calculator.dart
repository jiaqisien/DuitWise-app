// This calculator summarises personal transactions for financial reports.

import '../../../personal_transactions/domain/entities/personal_transaction.dart';
import '../../../personal_transactions/domain/entities/personal_transaction_enums.dart';
import '../entities/personal_financial_report.dart';

abstract final class PersonalFinancialReportCalculator {
  static PersonalFinancialReport calculate({
    required List<PersonalTransaction> transactions,
    required DateTime startAt,
    required DateTime endAt,
  }) {
    if (endAt.isBefore(startAt)) {
      throw ArgumentError(
        'The report end date cannot be before the start date.',
      );
    }

    var totalIncomeMinor = 0;
    var totalExpenseMinor = 0;

    final expenseByCategoryMinor = <String, int>{};
    final monthlyExpenseMap = <String, int>{};

    for (final transaction in transactions) {
      final isConfirmed =
          transaction.status == PersonalTransactionStatus.confirmed;

      final isWithinPeriod =
          !transaction.occurredAt.isBefore(startAt) &&
          !transaction.occurredAt.isAfter(endAt);

      if (!isConfirmed || !isWithinPeriod) {
        continue;
      }

      if (transaction.type == PersonalTransactionType.income) {
        totalIncomeMinor += transaction.amount.minorUnits;
        continue;
      }

      totalExpenseMinor += transaction.amount.minorUnits;

      expenseByCategoryMinor.update(transaction.categoryId, (currentAmount) {
        return currentAmount + transaction.amount.minorUnits;
      }, ifAbsent: () => transaction.amount.minorUnits);

      final monthKey =
          '${transaction.occurredAt.year}-'
          '${transaction.occurredAt.month.toString().padLeft(2, '0')}';

      monthlyExpenseMap.update(monthKey, (currentAmount) {
        return currentAmount + transaction.amount.minorUnits;
      }, ifAbsent: () => transaction.amount.minorUnits);
    }

    final sortedMonthKeys = monthlyExpenseMap.keys.toList()..sort();

    final monthlyExpenseTotals = sortedMonthKeys.map((monthKey) {
      final parts = monthKey.split('-');

      return MonthlyExpenseTotal(
        year: int.parse(parts[0]),
        month: int.parse(parts[1]),
        amountMinor: monthlyExpenseMap[monthKey]!,
      );
    }).toList();

    return PersonalFinancialReport(
      totalIncomeMinor: totalIncomeMinor,
      totalExpenseMinor: totalExpenseMinor,
      balanceMinor: totalIncomeMinor - totalExpenseMinor,
      expenseByCategoryMinor: Map.unmodifiable(expenseByCategoryMinor),
      monthlyExpenseTotals: List.unmodifiable(monthlyExpenseTotals),
    );
  }
}
