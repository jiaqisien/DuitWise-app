class MonthlyExpenseTotal {
  const MonthlyExpenseTotal({
    required this.year,
    required this.month,
    required this.amountMinor,
  });

  final int year;
  final int month;
  final int amountMinor;
}

class PersonalFinancialReport {
  const PersonalFinancialReport({
    required this.totalIncomeMinor,
    required this.totalExpenseMinor,
    required this.balanceMinor,
    required this.expenseByCategoryMinor,
    required this.monthlyExpenseTotals,
  });

  final int totalIncomeMinor;
  final int totalExpenseMinor;
  final int balanceMinor;
  final Map<String, int> expenseByCategoryMinor;
  final List<MonthlyExpenseTotal> monthlyExpenseTotals;
}
