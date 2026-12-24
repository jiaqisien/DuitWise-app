// This screen displays personal financial summaries, categories and trends.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/app_colours.dart';
import '../../../../app/app_styles.dart';
import '../../../../core/domain/value_objects/money.dart';
import '../../../../core/presentation/widgets/app_page_scaffold.dart';
import '../../../personal_transactions/application/personal_transaction_providers.dart';
import '../../../personal_transactions/domain/entities/transaction_category.dart';
import '../../application/personal_report_providers.dart';
import '../../domain/entities/personal_financial_report.dart';
import '../../domain/entities/personal_report_period.dart';
import '../report_category_colours.dart';
import '../widgets/report_charts.dart';
import '../../../../core/presentation/widgets/responsive_amount_text.dart';

class PersonalFinancialReportScreen extends ConsumerWidget {
  const PersonalFinancialReportScreen({super.key});

  static const List<String> _monthNames = [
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

  static const List<String> _shortMonthNames = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  String _formatMoney(int minorUnits) {
    if (minorUnits < 0) {
      return '-${Money(minorUnits: minorUnits.abs()).formatted}';
    }

    return Money(minorUnits: minorUnits).formatted;
  }

  List<int> _availableYears(List<int> transactionYears, int selectedYear) {
    final now = DateTime.now();
    final years = <int>{
      ...transactionYears,
      selectedYear,
      now.year,
      now.year + 1,
    }.toList();

    years.sort((first, second) => second.compareTo(first));

    return years;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedPeriod = ref.watch(personalReportPeriodProvider);
    final report = ref.watch(personalFinancialReportProvider);
    final transactions = ref.watch(personalTransactionsProvider);

    final transactionYears = transactions.maybeWhen(
      data: (items) => items.map((item) => item.occurredAt.year).toList(),
      orElse: () => <int>[],
    );

    final availableYears = _availableYears(
      transactionYears,
      selectedPeriod.year,
    );

    return AppPageScaffold(
      title: 'Financial Reports',
      onBack: () => context.pop(),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(17, 17, 17, 28),
        children: [
          _ReportModeSelector(
            selectedMode: selectedPeriod.mode,
            onSelected: (mode) {
              ref.read(personalReportPeriodProvider.notifier).selectMode(mode);
            },
          ),
          const SizedBox(height: 28),
          _PeriodSelector(
            selectedPeriod: selectedPeriod,
            availableYears: availableYears,
            monthNames: _monthNames,
            onMonthSelected: (month) {
              ref
                  .read(personalReportPeriodProvider.notifier)
                  .selectMonth(month);
            },
            onYearSelected: (year) {
              ref.read(personalReportPeriodProvider.notifier).selectYear(year);
            },
          ),
          const SizedBox(height: 18),
          report.when(
            loading: () => const Padding(
              padding: EdgeInsets.all(48),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (error, stackTrace) => const _ReportErrorView(),
            data: (result) => _ReportContent(
              report: result,
              selectedPeriod: selectedPeriod,
              monthNames: _monthNames,
              shortMonthNames: _shortMonthNames,
              formatMoney: _formatMoney,
            ),
          ),
        ],
      ),
    );
  }
}

class _ReportModeSelector extends StatelessWidget {
  const _ReportModeSelector({
    required this.selectedMode,
    required this.onSelected,
  });

  final PersonalReportMode selectedMode;
  final ValueChanged<PersonalReportMode> onSelected;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _ModeButton(
          text: 'Monthly',
          selected: selectedMode == PersonalReportMode.monthly,
          onPressed: () {
            onSelected(PersonalReportMode.monthly);
          },
        ),
        const SizedBox(width: 13),
        _ModeButton(
          text: 'Yearly',
          selected: selectedMode == PersonalReportMode.yearly,
          onPressed: () {
            onSelected(PersonalReportMode.yearly);
          },
        ),
      ],
    );
  }
}

class _ModeButton extends StatelessWidget {
  const _ModeButton({
    required this.text,
    required this.selected,
    required this.onPressed,
  });

  final String text;
  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(19),
        boxShadow: const [AppStyles.gentleShadow],
      ),
      child: SizedBox(
        width: 88,
        height: 34,
        child: OutlinedButton(
          onPressed: onPressed,
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColours.ink,
            backgroundColor: selected
                ? AppColours.signInYellow
                : AppColours.white,
            padding: EdgeInsets.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            side: const BorderSide(color: AppColours.ink, width: 1),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(19),
            ),
            textStyle: const TextStyle(
              fontFamily: 'Farsan',
              fontSize: 20,
              letterSpacing: 1,
              height: 1,
            ),
          ),
          child: Text(text),
        ),
      ),
    );
  }
}

class _PeriodSelector extends StatelessWidget {
  const _PeriodSelector({
    required this.selectedPeriod,
    required this.availableYears,
    required this.monthNames,
    required this.onMonthSelected,
    required this.onYearSelected,
  });

  final PersonalReportPeriod selectedPeriod;
  final List<int> availableYears;
  final List<String> monthNames;
  final ValueChanged<int> onMonthSelected;
  final ValueChanged<int> onYearSelected;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 38,
      padding: const EdgeInsets.symmetric(horizontal: 13),
      decoration: AppStyles.outlinedSurface(
        color: AppColours.paleYellow,
        radius: 19,
      ),
      child: selectedPeriod.isMonthly
          ? Row(
              children: [
                Expanded(
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<int>(
                      value: selectedPeriod.month,
                      isExpanded: true,
                      borderRadius: BorderRadius.circular(19),
                      dropdownColor: AppColours.white,
                      icon: const Icon(
                        Icons.arrow_drop_down,
                        color: AppColours.ink,
                      ),
                      style: const TextStyle(
                        fontFamily: 'Farsan',
                        color: AppColours.ink,
                        fontSize: 18,
                        letterSpacing: 0.5,
                      ),
                      items: List.generate(monthNames.length, (index) {
                        return DropdownMenuItem(
                          value: index + 1,
                          child: Text(monthNames[index]),
                        );
                      }),
                      onChanged: (month) {
                        if (month != null) {
                          onMonthSelected(month);
                        }
                      },
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                SizedBox(
                  width: 78,
                  child: _YearDropdown(
                    selectedYear: selectedPeriod.year,
                    availableYears: availableYears,
                    onSelected: onYearSelected,
                  ),
                ),
              ],
            )
          : _YearDropdown(
              selectedYear: selectedPeriod.year,
              availableYears: availableYears,
              onSelected: onYearSelected,
            ),
    );
  }
}

class _YearDropdown extends StatelessWidget {
  const _YearDropdown({
    required this.selectedYear,
    required this.availableYears,
    required this.onSelected,
  });

  final int selectedYear;
  final List<int> availableYears;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return DropdownButtonHideUnderline(
      child: DropdownButton<int>(
        value: selectedYear,
        isExpanded: true,
        borderRadius: BorderRadius.circular(19),
        dropdownColor: AppColours.white,
        icon: const Icon(Icons.arrow_drop_down, color: AppColours.ink),
        style: const TextStyle(
          fontFamily: 'Farsan',
          color: AppColours.ink,
          fontSize: 18,
          letterSpacing: 0.5,
        ),
        items: availableYears.map((year) {
          return DropdownMenuItem(value: year, child: Text(year.toString()));
        }).toList(),
        onChanged: (year) {
          if (year != null) {
            onSelected(year);
          }
        },
      ),
    );
  }
}

class _ReportContent extends StatelessWidget {
  const _ReportContent({
    required this.report,
    required this.selectedPeriod,
    required this.monthNames,
    required this.shortMonthNames,
    required this.formatMoney,
  });

  final PersonalFinancialReport report;
  final PersonalReportPeriod selectedPeriod;
  final List<String> monthNames;
  final List<String> shortMonthNames;
  final String Function(int) formatMoney;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _BalanceCard(
          balance: formatMoney(report.balanceMinor),
          income: formatMoney(report.totalIncomeMinor),
          expenses: formatMoney(report.totalExpenseMinor),
        ),
        const SizedBox(height: 17),
        _ExpenseBreakdownCard(
          report: report,
          title: selectedPeriod.isMonthly
              ? '${monthNames[selectedPeriod.month! - 1]} expenses'
              : '${selectedPeriod.year} expenses',
          formatMoney: formatMoney,
        ),
        if (selectedPeriod.isYearly) ...[
          const SizedBox(height: 25),
          _SpendingTrendsCard(
            report: report,
            selectedYear: selectedPeriod.year,
            shortMonthNames: shortMonthNames,
            formatMoney: formatMoney,
          ),
        ],
      ],
    );
  }
}

class _BalanceCard extends StatelessWidget {
  const _BalanceCard({
    required this.balance,
    required this.income,
    required this.expenses,
  });

  final String balance;
  final String income;
  final String expenses;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: AppStyles.outlinedSurface(
        color: AppColours.white,
        radius: 19,
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
            child: Column(
              children: [
                const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.account_balance_wallet_outlined,
                      color: AppColours.ink,
                      size: 18,
                    ),
                    SizedBox(width: 6),
                    Text(
                      'Balance',
                      style: TextStyle(
                        color: AppColours.ink,
                        fontSize: 20,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                ResponsiveAmountText(
                  amount: balance,
                  maximumWidth: 280,
                  alignment: Alignment.center,
                  style: const TextStyle(
                    color: AppColours.ink,
                    fontSize: 20,
                    letterSpacing: 0.5,
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, thickness: 1, color: AppColours.ink),
          Row(
            children: [
              Expanded(
                child: _BalanceAmount(
                  title: 'Income',
                  value: income,
                  icon: Icons.arrow_downward,
                  colour: AppColours.activeGreen,
                ),
              ),
              const SizedBox(
                height: 67,
                child: VerticalDivider(
                  width: 1,
                  thickness: 1,
                  color: AppColours.ink,
                ),
              ),
              Expanded(
                child: _BalanceAmount(
                  title: 'Expenses',
                  value: expenses,
                  icon: Icons.arrow_upward,
                  colour: AppColours.deleteRed,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _BalanceAmount extends StatelessWidget {
  const _BalanceAmount({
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
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: colour, size: 16),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  title,
                  textAlign: TextAlign.center,
                  softWrap: true,
                  style: const TextStyle(
                    color: AppColours.ink,
                    fontSize: 20,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          ResponsiveAmountText(
            amount: value,
            maximumWidth: 130,
            alignment: Alignment.center,
            style: TextStyle(color: colour, fontSize: 20, letterSpacing: 0.5),
          ),
        ],
      ),
    );
  }
}

class _ExpenseBreakdownCard extends StatelessWidget {
  const _ExpenseBreakdownCard({
    required this.report,
    required this.title,
    required this.formatMoney,
  });

  final PersonalFinancialReport report;
  final String title;
  final String Function(int) formatMoney;

  @override
  Widget build(BuildContext context) {
    final categoryEntries = report.expenseByCategoryMinor.entries.toList()
      ..sort((first, second) {
        return second.value.compareTo(first.value);
      });

    final chartSegments = categoryEntries.map((entry) {
      return ReportChartSegment(
        value: entry.value.toDouble(),
        colour: ReportCategoryColours.forCategory(entry.key),
      );
    }).toList();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 13, 14, 17),
      decoration: AppStyles.outlinedSurface(
        color: AppColours.white,
        radius: 19,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            softWrap: true,
            style: const TextStyle(
              color: AppColours.ink,
              fontSize: 25,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: 13),
          Center(
            child: ReportDoughnutChart(
              segments: chartSegments,
              centreTitle: 'Total expenses',
              centreValue: formatMoney(report.totalExpenseMinor),
            ),
          ),
          const SizedBox(height: 16),
          if (categoryEntries.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Center(
                child: Text(
                  'No expenses for this period',
                  textAlign: TextAlign.center,
                  softWrap: true,
                  style: TextStyle(color: AppColours.mutedText, fontSize: 20),
                ),
              ),
            )
          else
            for (var index = 0; index < categoryEntries.length; index++) ...[
              _CategoryBreakdownRow(
                categoryId: categoryEntries[index].key,
                amountMinor: categoryEntries[index].value,
                totalExpenseMinor: report.totalExpenseMinor,
                formatMoney: formatMoney,
              ),
              if (index < categoryEntries.length - 1)
                const SizedBox(height: 12),
            ],
        ],
      ),
    );
  }
}

class _CategoryBreakdownRow extends StatelessWidget {
  const _CategoryBreakdownRow({
    required this.categoryId,
    required this.amountMinor,
    required this.totalExpenseMinor,
    required this.formatMoney,
  });

  final String categoryId;
  final int amountMinor;
  final int totalExpenseMinor;
  final String Function(int) formatMoney;

  @override
  Widget build(BuildContext context) {
    final colour = ReportCategoryColours.forCategory(categoryId);
    final proportion = totalExpenseMinor == 0
        ? 0.0
        : amountMinor / totalExpenseMinor;
    final percentage = proportion * 100;

    return Column(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 8,
              height: 8,
              margin: const EdgeInsets.only(top: 5),
              decoration: BoxDecoration(color: colour, shape: BoxShape.circle),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                PredefinedTransactionCategories.nameFor(categoryId),
                softWrap: true,
                style: const TextStyle(
                  color: AppColours.ink,
                  fontSize: 20,
                  letterSpacing: 0.3,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                ResponsiveAmountText(
                  amount: formatMoney(amountMinor),
                  maximumWidth: 110,
                  alignment: Alignment.centerRight,
                  style: const TextStyle(
                    color: AppColours.ink,
                    fontSize: 20,
                    letterSpacing: 0.3,
                  ),
                ),
                Text(
                  '${percentage.toStringAsFixed(1)}%',
                  textAlign: TextAlign.right,
                  style: const TextStyle(color: AppColours.ink, fontSize: 15),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 5),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: proportion.clamp(0.0, 1.0),
            minHeight: 6,
            backgroundColor: AppColours.progressTrack,
            valueColor: AlwaysStoppedAnimation<Color>(colour),
          ),
        ),
      ],
    );
  }
}

class _SpendingTrendsCard extends StatefulWidget {
  const _SpendingTrendsCard({
    required this.report,
    required this.selectedYear,
    required this.shortMonthNames,
    required this.formatMoney,
  });

  final PersonalFinancialReport report;
  final int selectedYear;
  final List<String> shortMonthNames;
  final String Function(int) formatMoney;

  @override
  State<_SpendingTrendsCard> createState() {
    return _SpendingTrendsCardState();
  }
}

class _SpendingTrendsCardState extends State<_SpendingTrendsCard> {
  late int _selectedMonth;

  @override
  void initState() {
    super.initState();
    _selectedMonth = _latestMonthWithSpending(_monthlyAmounts);
  }

  @override
  void didUpdateWidget(covariant _SpendingTrendsCard oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.selectedYear != widget.selectedYear ||
        oldWidget.report != widget.report) {
      _selectedMonth = _latestMonthWithSpending(_monthlyAmounts);
    }
  }

  Map<int, int> get _monthlyAmounts {
    return <int, int>{
      for (final total in widget.report.monthlyExpenseTotals)
        total.month: total.amountMinor,
    };
  }

  @override
  Widget build(BuildContext context) {
    final monthlyAmounts = _monthlyAmounts;
    final selectedAmount = monthlyAmounts[_selectedMonth] ?? 0;
    final previousAmount = _selectedMonth > 1
        ? monthlyAmounts[_selectedMonth - 1] ?? 0
        : 0;

    final differenceText = _differenceText(selectedAmount, previousAmount);

    final bars = List.generate(12, (index) {
      final month = index + 1;

      return ReportMonthlyBar(
        label: widget.shortMonthNames[index],
        value: (monthlyAmounts[month] ?? 0).toDouble(),
        highlighted: month == _selectedMonth,
      );
    });

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 13, 14, 17),
      decoration: AppStyles.outlinedSurface(
        color: AppColours.white,
        radius: 19,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Spending trends',
            style: TextStyle(
              color: AppColours.ink,
              fontSize: 25,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            '${widget.shortMonthNames[_selectedMonth - 1]} '
            '${widget.selectedYear} spending',
            softWrap: true,
            style: const TextStyle(
              color: AppColours.ink,
              fontSize: 18,
              letterSpacing: 0.3,
            ),
          ),
          const SizedBox(height: 2),
          ResponsiveAmountText(
            amount: widget.formatMoney(selectedAmount),
            maximumWidth: 260,
            alignment: Alignment.centerLeft,
            style: const TextStyle(
              color: AppColours.ink,
              fontSize: 25,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            differenceText,
            softWrap: true,
            style: TextStyle(
              color: selectedAmount <= previousAmount
                  ? AppColours.activeGreen
                  : AppColours.deleteRed,
              fontSize: 18,
              letterSpacing: 0.3,
            ),
          ),
          const SizedBox(height: 15),
          ReportBarChart(
            bars: bars,
            onBarSelected: (month) {
              setState(() {
                _selectedMonth = month;
              });
            },
          ),
          const SizedBox(height: 15),
          const Center(
            child: Text(
              'Select a month to view spending amount',
              textAlign: TextAlign.center,
              softWrap: true,
              style: TextStyle(color: AppColours.mutedText, fontSize: 18),
            ),
          ),
        ],
      ),
    );
  }

  int _latestMonthWithSpending(Map<int, int> monthlyAmounts) {
    if (monthlyAmounts.isEmpty) {
      return 1;
    }

    final months = monthlyAmounts.keys.toList()..sort();

    return months.last;
  }

  String _differenceText(int selectedAmount, int previousAmount) {
    if (previousAmount == 0) {
      return selectedAmount == 0
          ? 'No spending recorded'
          : '${widget.formatMoney(selectedAmount)} more than previous month';
    }

    final difference = selectedAmount - previousAmount;

    if (difference == 0) {
      return 'Same spending as previous month';
    }

    if (difference < 0) {
      return '${widget.formatMoney(difference.abs())} less than previous month';
    }

    return '${widget.formatMoney(difference)} more than previous month';
  }
}

class _ReportErrorView extends StatelessWidget {
  const _ReportErrorView();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: AppStyles.outlinedSurface(
        color: AppColours.white,
        radius: 19,
      ),
      child: const Center(
        child: Text(
          'Unable to generate the financial report.',
          textAlign: TextAlign.center,
          softWrap: true,
          style: TextStyle(color: AppColours.ink, fontSize: 15),
        ),
      ),
    );
  }
}
