import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/domain/value_objects/money.dart';
import '../../../personal_transactions/domain/entities/transaction_category.dart';
import '../../application/personal_report_providers.dart';
import '../../domain/entities/personal_financial_report.dart';
import '../../domain/entities/personal_report_period.dart';
import '../../../../core/presentation/widgets/responsive_amount_text.dart';

class PersonalFinancialReportScreen extends ConsumerWidget {
  const PersonalFinancialReportScreen({super.key});

  static const _monthNames = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  String _formatMoney(int minorUnits) {
    if (minorUnits < 0) {
      return '-${Money(minorUnits: minorUnits.abs()).formatted}';
    }

    return Money(minorUnits: minorUnits).formatted;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedPeriod = ref.watch(personalReportPeriodProvider);
    final report = ref.watch(personalFinancialReportProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Financial reports')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          DropdownButton<PersonalReportPeriod>(
            value: selectedPeriod,
            isExpanded: true,
            items: PersonalReportPeriod.values.map((period) {
              return DropdownMenuItem(value: period, child: Text(period.label));
            }).toList(),
            onChanged: (period) {
              if (period == null) {
                return;
              }

              ref
                  .read(personalReportPeriodProvider.notifier)
                  .selectPeriod(period);
            },
          ),
          const SizedBox(height: 16),
          report.when(
            loading: () => const Padding(
              padding: EdgeInsets.all(48),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (error, stackTrace) => const _ReportErrorView(),
            data: (result) => _buildReport(context, result),
          ),
        ],
      ),
    );
  }

  Widget _buildReport(BuildContext context, PersonalFinancialReport report) {
    final categoryEntries = report.expenseByCategoryMinor.entries.toList()
      ..sort((first, second) {
        return second.value.compareTo(first.value);
      });

    final highestMonthlyExpense = report.monthlyExpenseTotals.fold<int>(0, (
      highest,
      month,
    ) {
      return month.amountMinor > highest ? month.amountMinor : highest;
    });

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: double.infinity,
          child: _SummaryCard(
            title: 'Balance',
            value: _formatMoney(report.balanceMinor),
            icon: Icons.account_balance_wallet_outlined,
            colour: report.balanceMinor >= 0
                ? Colors.blue
                : Theme.of(context).colorScheme.error,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _SummaryCard(
                title: 'Income',
                value: _formatMoney(report.totalIncomeMinor),
                icon: Icons.arrow_downward,
                colour: Colors.green,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _SummaryCard(
                title: 'Expenses',
                value: _formatMoney(report.totalExpenseMinor),
                icon: Icons.arrow_upward,
                colour: Theme.of(context).colorScheme.error,
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        Text(
          'Spending by category',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 12),
        if (categoryEntries.isEmpty)
          const _EmptySection(message: 'No expense records for this period.')
        else
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: categoryEntries.map((entry) {
                  final progress = report.totalExpenseMinor == 0
                      ? 0.0
                      : entry.value / report.totalExpenseMinor;

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                PredefinedTransactionCategories.nameFor(
                                  entry.key,
                                ),
                              ),
                            ),
                            ResponsiveAmountText(
                              amount: _formatMoney(entry.value),
                              maximumWidth: 140,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        LinearProgressIndicator(
                          value: progress.clamp(0.0, 1.0),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
        const SizedBox(height: 24),
        Text('Monthly spending', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 12),
        if (report.monthlyExpenseTotals.isEmpty)
          const _EmptySection(message: 'No monthly spending to display.')
        else
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: report.monthlyExpenseTotals.map((month) {
                  final progress = highestMonthlyExpense == 0
                      ? 0.0
                      : month.amountMinor / highestMonthlyExpense;

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                '${_monthNames[month.month - 1]} '
                                '${month.year}',
                              ),
                            ),
                            ResponsiveAmountText(
                              amount: _formatMoney(month.amountMinor),
                              maximumWidth: 140,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        LinearProgressIndicator(
                          value: progress.clamp(0.0, 1.0),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
      ],
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.colour,
  });

  final String title;
  final String value;
  final IconData icon;
  final Color colour;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Icon(icon, color: colour),
            const SizedBox(height: 8),
            Text(title),
            const SizedBox(height: 4),
            ResponsiveAmountText(
              amount: value,
              maximumWidth: 140,
              alignment: Alignment.center,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: colour,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptySection extends StatelessWidget {
  const _EmptySection({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Center(child: Text(message, textAlign: TextAlign.center)),
      ),
    );
  }
}

class _ReportErrorView extends StatelessWidget {
  const _ReportErrorView();

  @override
  Widget build(BuildContext context) {
    return const Card(
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Center(
          child: Text(
            'Unable to generate the financial report.',
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}
