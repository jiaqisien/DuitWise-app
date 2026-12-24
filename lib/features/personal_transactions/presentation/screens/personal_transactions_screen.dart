// This screen lists personal transactions with search and date navigation.

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/app_colours.dart';
import '../../../../app/app_styles.dart';
import '../../../../app/router.dart';
import '../../../../core/domain/value_objects/money.dart';
import '../../../../core/presentation/widgets/app_page_scaffold.dart';
import '../../../../core/presentation/widgets/responsive_amount_text.dart';
import '../../application/personal_transaction_providers.dart';
import '../../domain/entities/personal_transaction.dart';
import '../../domain/entities/personal_transaction_enums.dart';
import '../../domain/entities/transaction_category.dart';
import '../icons/transaction_category_icons.dart';

class PersonalTransactionsScreen extends ConsumerStatefulWidget {
  const PersonalTransactionsScreen({super.key});

  @override
  ConsumerState<PersonalTransactionsScreen> createState() {
    return _PersonalTransactionsScreenState();
  }
}

class _PersonalTransactionsScreenState
    extends ConsumerState<PersonalTransactionsScreen> {
  final TextEditingController _searchController = TextEditingController();

  late int _selectedMonth;
  late int _selectedYear;
  String _searchText = '';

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

  @override
  void initState() {
    super.initState();

    final now = DateTime.now();
    _selectedMonth = now.month;
    _selectedYear = now.year;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String _formatDate(DateTime date) {
    return '${_monthNames[date.month - 1]} ${date.day}, ${date.year}';
  }

  String _formatShortDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');

    return '$day/$month/${date.year}';
  }

  List<int> _availableYears(List<PersonalTransaction> transactions) {
    final years = transactions
        .map((transaction) => transaction.occurredAt.year)
        .toSet();

    years.add(DateTime.now().year);
    years.add(_selectedYear);

    final sortedYears = years.toList()
      ..sort((first, second) => second.compareTo(first));

    return sortedYears;
  }

  bool _matchesSearch(PersonalTransaction transaction) {
    final query = _searchText.trim().toLowerCase();

    if (query.isEmpty) {
      return true;
    }

    final categoryName = PredefinedTransactionCategories.nameFor(
      transaction.categoryId,
    ).toLowerCase();

    final note = transaction.note?.toLowerCase() ?? '';
    final amount = transaction.amount.formatted.toLowerCase();

    return categoryName.contains(query) ||
        note.contains(query) ||
        amount.contains(query);
  }

  List<PersonalTransaction> _filterTransactions(
    List<PersonalTransaction> transactions,
  ) {
    final filteredTransactions = transactions.where((transaction) {
      final isSelectedMonth =
          transaction.occurredAt.month == _selectedMonth &&
          transaction.occurredAt.year == _selectedYear;

      return isSelectedMonth && _matchesSearch(transaction);
    }).toList();

    filteredTransactions.sort(
      (first, second) => second.occurredAt.compareTo(first.occurredAt),
    );

    return filteredTransactions;
  }

  List<PersonalTransaction> _transactionsForSelectedPeriod(
    List<PersonalTransaction> transactions,
  ) {
    return transactions
        .where((transaction) {
          return transaction.occurredAt.month == _selectedMonth &&
              transaction.occurredAt.year == _selectedYear;
        })
        .toList(growable: false);
  }

  int _monthlyTotal(List<PersonalTransaction> transactions) {
    return transactions.fold<int>(
      0,
      (total, transaction) => total + transaction.amount.minorUnits,
    );
  }

  String _formatMoney(int minorUnits) {
    if (minorUnits < 0) {
      return '-${Money(minorUnits: minorUnits.abs()).formatted}';
    }

    return Money(minorUnits: minorUnits).formatted;
  }

  Widget _buildMonthlySummary({
    required int monthlyCount,
    required int visibleCount,
    required int totalMinor,
  }) {
    final hasSearch = _searchText.trim().isNotEmpty;

    final countText = hasSearch
        ? '$visibleCount of $monthlyCount transactions'
        : '$monthlyCount transaction${monthlyCount == 1 ? '' : 's'}';

    return Padding(
      padding: const EdgeInsets.fromLTRB(17, 10, 27, 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              countText,
              style: const TextStyle(
                fontFamily: 'Farsan',
                color: AppColours.ink,
                fontSize: 17,
              ),
            ),
          ),
          const SizedBox(width: 10),
          ResponsiveAmountText(
            amount: '${_formatMoney(totalMinor)} total',
            maximumWidth: 135,
            alignment: Alignment.centerRight,
            style: const TextStyle(
              fontFamily: 'Farsan',
              color: AppColours.mutedText,
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }

  Map<DateTime, List<PersonalTransaction>> _groupTransactionsByDate(
    List<PersonalTransaction> transactions,
  ) {
    final groupedTransactions = <DateTime, List<PersonalTransaction>>{};

    for (final transaction in transactions) {
      final date = DateTime(
        transaction.occurredAt.year,
        transaction.occurredAt.month,
        transaction.occurredAt.day,
      );

      groupedTransactions.putIfAbsent(date, () => []);
      groupedTransactions[date]!.add(transaction);
    }

    return groupedTransactions;
  }

  @override
  Widget build(BuildContext context) {
    final transactions = ref.watch(personalTransactionsProvider);
    final availableYears = transactions.maybeWhen(
      data: _availableYears,
      orElse: () => <int>[_selectedYear],
    );

    return AppPageScaffold(
      title: 'Personal Transactions',
      onBack: () => context.pop(),
      child: Column(
        children: [
          _MonthBar(
            selectedMonth: _selectedMonth,
            monthNames: _monthNames,
            onMonthSelected: (month) {
              setState(() {
                _selectedMonth = month;
              });
            },
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(17, 16, 17, 0),
            child: Row(
              children: [
                Expanded(
                  child: _TransactionSearchBar(
                    controller: _searchController,
                    onChanged: (value) {
                      setState(() {
                        _searchText = value;
                      });
                    },
                  ),
                ),
                const SizedBox(width: 10),
                SizedBox(
                  width: 105,
                  child: _YearSelector(
                    selectedYear: _selectedYear,
                    years: availableYears,
                    onYearSelected: (year) {
                      setState(() {
                        _selectedYear = year;
                      });
                    },
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: transactions.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, stackTrace) => _ErrorView(
                onRetry: () {
                  ref.invalidate(personalTransactionsProvider);
                },
              ),
              data: (items) {
                final monthlyTransactions = _transactionsForSelectedPeriod(
                  items,
                );
                final filteredTransactions = _filterTransactions(
                  monthlyTransactions,
                );
                final groupedTransactions = _groupTransactionsByDate(
                  filteredTransactions,
                );

                return Column(
                  children: [
                    _buildMonthlySummary(
                      monthlyCount: monthlyTransactions.length,
                      visibleCount: filteredTransactions.length,
                      totalMinor: _monthlyTotal(monthlyTransactions),
                    ),
                    const Divider(
                      height: 1,
                      thickness: 1,
                      color: AppColours.progressTrack,
                    ),
                    Expanded(
                      child: RefreshIndicator(
                        onRefresh: () async {
                          ref.invalidate(personalTransactionsProvider);
                          await ref.read(personalTransactionsProvider.future);
                        },
                        child: groupedTransactions.isEmpty
                            ? _EmptyTransactionView(
                                hasSearchText: _searchText.trim().isNotEmpty,
                                selectedMonth: _monthNames[_selectedMonth - 1],
                                selectedYear: _selectedYear,
                              )
                            : ListView(
                                physics: const AlwaysScrollableScrollPhysics(),
                                padding: const EdgeInsets.fromLTRB(
                                  17,
                                  0,
                                  17,
                                  16,
                                ),
                                children: [
                                  for (final group
                                      in groupedTransactions.entries) ...[
                                    _DateHeading(text: _formatDate(group.key)),
                                    const SizedBox(height: 10),
                                    for (
                                      var index = 0;
                                      index < group.value.length;
                                      index++
                                    ) ...[
                                      _TransactionCard(
                                        transaction: group.value[index],
                                        formattedDate: _formatShortDate(
                                          group.value[index].occurredAt,
                                        ),
                                      ),
                                      if (index < group.value.length - 1)
                                        const SizedBox(height: 12),
                                    ],
                                    const SizedBox(height: 14),
                                  ],
                                ],
                              ),
                      ),
                    ),
                    _TransactionActions(
                      onAddIncome: () {
                        context.push(
                          AppRoutes.addPersonalTransaction,
                          extra: PersonalTransactionType.income,
                        );
                      },
                      onAddExpense: () {
                        context.push(
                          AppRoutes.addPersonalTransaction,
                          extra: PersonalTransactionType.expense,
                        );
                      },
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _YearSelector extends StatelessWidget {
  const _YearSelector({
    required this.selectedYear,
    required this.years,
    required this.onYearSelected,
  });

  final int selectedYear;
  final List<int> years;
  final ValueChanged<int> onYearSelected;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 36,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: AppColours.signInYellow,
        border: Border.all(color: AppColours.ink, width: 1),
        borderRadius: BorderRadius.circular(19),
        boxShadow: const [
          BoxShadow(
            color: Color(0x18000000),
            offset: Offset(0, 1),
            blurRadius: 2,
          ),
        ],
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<int>(
          value: selectedYear,
          isExpanded: true,
          borderRadius: BorderRadius.circular(16),
          dropdownColor: AppColours.white,
          icon: const Icon(
            Icons.keyboard_arrow_down,
            color: AppColours.ink,
            size: 22,
          ),
          style: const TextStyle(
            fontFamily: 'Farsan',
            color: AppColours.ink,
            fontSize: 18,
            letterSpacing: 0.5,
          ),
          selectedItemBuilder: (context) {
            return years.map((year) {
              return Align(
                alignment: Alignment.centerLeft,
                child: Text(year.toString()),
              );
            }).toList();
          },
          items: years.map((year) {
            return DropdownMenuItem<int>(
              value: year,
              child: Text(year.toString()),
            );
          }).toList(),
          onChanged: (year) {
            if (year != null) {
              onYearSelected(year);
            }
          },
        ),
      ),
    );
  }
}

class _MonthBar extends StatefulWidget {
  const _MonthBar({
    required this.selectedMonth,
    required this.monthNames,
    required this.onMonthSelected,
  });

  final int selectedMonth;
  final List<String> monthNames;
  final ValueChanged<int> onMonthSelected;

  @override
  State<_MonthBar> createState() => _MonthBarState();
}

class _MonthBarState extends State<_MonthBar> {
  late final ScrollController _scrollController;
  late final List<GlobalKey> _monthKeys;

  bool _canScrollLeft = false;
  bool _canScrollRight = false;

  @override
  void initState() {
    super.initState();

    _scrollController = ScrollController();
    _monthKeys = List.generate(
      widget.monthNames.length,
      (index) => GlobalKey(),
    );

    _scrollController.addListener(_updateArrowStates);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _revealSelectedMonth();
      _updateArrowStates();
    });
  }

  @override
  void didUpdateWidget(covariant _MonthBar oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.selectedMonth != widget.selectedMonth) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _revealSelectedMonth();
      });
    }
  }

  @override
  void dispose() {
    _scrollController.removeListener(_updateArrowStates);
    _scrollController.dispose();
    super.dispose();
  }

  void _updateArrowStates() {
    if (!_scrollController.hasClients) {
      return;
    }

    final position = _scrollController.position;
    final canScrollLeft = position.pixels > position.minScrollExtent + 1;
    final canScrollRight = position.pixels < position.maxScrollExtent - 1;

    if (canScrollLeft == _canScrollLeft && canScrollRight == _canScrollRight) {
      return;
    }

    if (!mounted) {
      return;
    }

    setState(() {
      _canScrollLeft = canScrollLeft;
      _canScrollRight = canScrollRight;
    });
  }

  void _revealSelectedMonth() {
    final selectedIndex = widget.selectedMonth - 1;

    if (selectedIndex < 0 || selectedIndex >= _monthKeys.length) {
      return;
    }

    final selectedContext = _monthKeys[selectedIndex].currentContext;

    if (selectedContext == null) {
      return;
    }

    Scrollable.ensureVisible(
      selectedContext,
      alignment: 0.5,
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
    );
  }

  void _scrollMonths(double distance) {
    if (!_scrollController.hasClients) {
      return;
    }

    final position = _scrollController.position;
    final targetOffset = (_scrollController.offset + distance).clamp(
      position.minScrollExtent,
      position.maxScrollExtent,
    );

    _scrollController.animateTo(
      targetOffset,
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 38,
      decoration: const BoxDecoration(
        color: AppColours.background,
        border: Border(bottom: BorderSide(color: AppColours.ink, width: 1)),
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: _canScrollLeft
                ? () {
                    _scrollMonths(-140);
                  }
                : null,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints.tightFor(width: 32, height: 38),
            splashRadius: 18,
            icon: const Icon(Icons.chevron_left, size: 23),
            color: AppColours.ink,
            disabledColor: AppColours.mutedText.withValues(alpha: 0.3),
            tooltip: 'Earlier months',
          ),
          Expanded(
            child: ScrollConfiguration(
              behavior: const _MonthScrollBehaviour(),
              child: SingleChildScrollView(
                controller: _scrollController,
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Row(
                  children: List.generate(widget.monthNames.length, (index) {
                    final month = index + 1;
                    final isSelected = month == widget.selectedMonth;

                    return InkWell(
                      key: _monthKeys[index],
                      onTap: () {
                        widget.onMonthSelected(month);
                      },
                      child: Container(
                        height: 38,
                        alignment: Alignment.center,
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        decoration: BoxDecoration(
                          border: Border(
                            bottom: BorderSide(
                              color: isSelected
                                  ? AppColours.signInYellow
                                  : Colors.transparent,
                              width: 3,
                            ),
                          ),
                        ),
                        child: Text(
                          widget.monthNames[index],
                          style: TextStyle(
                            color: AppColours.ink,
                            fontSize: 20,
                            letterSpacing: 0.5,
                            fontWeight: isSelected
                                ? FontWeight.w600
                                : FontWeight.w400,
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ),
            ),
          ),
          IconButton(
            onPressed: _canScrollRight
                ? () {
                    _scrollMonths(140);
                  }
                : null,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints.tightFor(width: 32, height: 38),
            splashRadius: 18,
            icon: const Icon(Icons.chevron_right, size: 23),
            color: AppColours.ink,
            disabledColor: AppColours.mutedText.withValues(alpha: 0.3),
            tooltip: 'Later months',
          ),
        ],
      ),
    );
  }
}

class _MonthScrollBehaviour extends MaterialScrollBehavior {
  const _MonthScrollBehaviour();

  @override
  Set<PointerDeviceKind> get dragDevices => {
    PointerDeviceKind.touch,
    PointerDeviceKind.mouse,
    PointerDeviceKind.trackpad,
    PointerDeviceKind.stylus,
  };
}

class _TransactionSearchBar extends StatelessWidget {
  const _TransactionSearchBar({
    required this.controller,
    required this.onChanged,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 36,
      decoration: BoxDecoration(
        color: AppColours.white,
        border: Border.all(color: AppColours.ink, width: 1),
        borderRadius: BorderRadius.circular(19),
        boxShadow: const [
          BoxShadow(
            color: Color(0x18000000),
            offset: Offset(0, 1),
            blurRadius: 2,
          ),
        ],
      ),
      child: TextField(
        controller: controller,
        onChanged: onChanged,
        style: const TextStyle(
          color: AppColours.ink,
          fontSize: 15,
          letterSpacing: 0.5,
        ),
        decoration: const InputDecoration(
          hintText: 'Search transactions',
          hintStyle: TextStyle(
            color: AppColours.mutedText,
            fontSize: 15,
            letterSpacing: 0.5,
          ),
          suffixIcon: Icon(Icons.search, color: AppColours.ink, size: 20),
          filled: false,
          isDense: true,
          contentPadding: EdgeInsets.fromLTRB(16, 15, 8, 6),
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
        ),
      ),
    );
  }
}

class _DateHeading extends StatelessWidget {
  const _DateHeading({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Text(
          text,
          style: const TextStyle(
            color: AppColours.ink,
            fontSize: 20,
            letterSpacing: 0.5,
          ),
        ),
      ),
    );
  }
}

class _TransactionCard extends StatelessWidget {
  const _TransactionCard({
    required this.transaction,
    required this.formattedDate,
  });

  final PersonalTransaction transaction;
  final String formattedDate;

  @override
  Widget build(BuildContext context) {
    final isIncome = transaction.type == PersonalTransactionType.income;
    final accentColour = isIncome
        ? AppColours.activeGreen
        : AppColours.deleteRed;
    final markerColour = isIncome ? AppColours.healthyGreen : AppColours.coral;
    final sign = isIncome ? '+' : '-';
    final categoryName = PredefinedTransactionCategories.nameFor(
      transaction.categoryId,
    );

    return InkWell(
      borderRadius: BorderRadius.circular(19),
      onTap: () {
        context.push(AppRoutes.personalTransactionDetails, extra: transaction);
      },
      child: Container(
        constraints: const BoxConstraints(minHeight: 76),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: AppStyles.outlinedSurface(
          color: AppColours.white,
          radius: 19,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: markerColour.withValues(alpha: 0.25),
                shape: BoxShape.circle,
              ),
              child: Icon(
                TransactionCategoryIcons.forCategory(transaction.categoryId),
                color: accentColour,
                size: 19,
              ),
            ),
            const SizedBox(width: 18),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    categoryName,
                    softWrap: true,
                    style: const TextStyle(
                      color: AppColours.ink,
                      fontSize: 20,
                      letterSpacing: 0.5,
                    ),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.calendar_month_outlined,
                        color: AppColours.ink,
                        size: 15,
                      ),
                      const SizedBox(width: 5),
                      Flexible(
                        child: Text(
                          formattedDate,
                          softWrap: true,
                          style: const TextStyle(
                            color: AppColours.ink,
                            fontSize: 18,
                            letterSpacing: 0.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(
                        padding: EdgeInsets.only(top: 1),
                        child: Icon(
                          Icons.notes_outlined,
                          color: AppColours.ink,
                          size: 15,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          transaction.note?.trim().isNotEmpty == true
                              ? transaction.note!
                              : 'No notes',
                          softWrap: true,
                          style: const TextStyle(
                            color: AppColours.ink,
                            fontSize: 18,
                            letterSpacing: 0.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            ResponsiveAmountText(
              amount: '$sign ${transaction.amount.formatted}',
              maximumWidth: 130,
              alignment: Alignment.centerRight,
              style: TextStyle(
                color: accentColour,
                fontSize: 20,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TransactionActions extends StatelessWidget {
  const _TransactionActions({
    required this.onAddIncome,
    required this.onAddExpense,
  });

  final VoidCallback onAddIncome;
  final VoidCallback onAddExpense;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(20, 8, 20, 16),
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton.icon(
              onPressed: onAddIncome,
              style: AppStyles.successActionButton,
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Add Income'),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: OutlinedButton.icon(
              onPressed: onAddExpense,
              style: AppStyles.neutralActionButton.copyWith(
                backgroundColor: const WidgetStatePropertyAll(AppColours.coral),
              ),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Add Expense'),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyTransactionView extends StatelessWidget {
  const _EmptyTransactionView({
    required this.hasSearchText,
    required this.selectedMonth,
    required this.selectedYear,
  });

  final bool hasSearchText;
  final String selectedMonth;
  final int selectedYear;

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(32),
      children: [
        const SizedBox(height: 70),
        const Icon(
          Icons.receipt_long_outlined,
          size: 52,
          color: AppColours.mutedText,
        ),
        const SizedBox(height: 12),
        Text(
          hasSearchText
              ? 'No matching transactions'
              : 'No transactions in $selectedMonth $selectedYear',
          textAlign: TextAlign.center,
          softWrap: true,
          style: const TextStyle(
            color: AppColours.ink,
            fontSize: 20,
            letterSpacing: 1,
          ),
        ),
      ],
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 56),
            const SizedBox(height: 16),
            const Text(
              'Unable to load your transactions.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            OutlinedButton(
              onPressed: onRetry,
              style: AppStyles.neutralActionButton,
              child: const Text('Try again'),
            ),
          ],
        ),
      ),
    );
  }
}
