import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter/gestures.dart';

import '../../../../app/app_colours.dart';
import '../../../../app/app_styles.dart';
import '../../../../app/router.dart';
import '../../../../core/presentation/widgets/app_page_scaffold.dart';
import '../../application/personal_transaction_providers.dart';
import '../../domain/entities/personal_transaction.dart';
import '../../domain/entities/personal_transaction_enums.dart';
import '../../domain/entities/transaction_category.dart';
import '../icons/transaction_category_icons.dart';
import '../../../../core/presentation/widgets/responsive_amount_text.dart';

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
          Expanded(
            child: transactions.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, stackTrace) => _ErrorView(
                onRetry: () {
                  ref.invalidate(personalTransactionsProvider);
                },
              ),
              data: (items) {
                final filteredTransactions = _filterTransactions(items);
                final groupedTransactions = _groupTransactionsByDate(
                  filteredTransactions,
                );

                return Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(17, 20, 17, 0),
                      child: _TransactionSearchBar(
                        controller: _searchController,
                        onChanged: (value) {
                          setState(() {
                            _searchText = value;
                          });
                        },
                      ),
                    ),
                    const SizedBox(height: 26),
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
                              )
                            : ListView(
                                physics: const AlwaysScrollableScrollPhysics(),
                                padding: const EdgeInsets.fromLTRB(17,0,17,16),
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

class _MonthBar extends StatelessWidget {
  const _MonthBar({
    required this.selectedMonth,
    required this.monthNames,
    required this.onMonthSelected,
  });

  final int selectedMonth;
  final List<String> monthNames;
  final ValueChanged<int> onMonthSelected;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 38,
      decoration: const BoxDecoration(
        color: AppColours.background,
        border: Border(bottom: BorderSide(color: AppColours.ink, width: 1)),
      ),
      child: ScrollConfiguration(
        behavior: const _MonthScrollBehaviour(),
        child: ListView.builder(
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 4),
          itemCount: monthNames.length,
          itemBuilder: (context, index) {
            final month = index + 1;
            final isSelected = month == selectedMonth;

            return InkWell(
              onTap: () => onMonthSelected(month),
              child: Container(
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
                  monthNames[index],
                  style: TextStyle(
                    color: AppColours.ink,
                    fontSize: 20,
                    letterSpacing: 0.5,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                  ),
                ),
              ),
            );
          },
        ),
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
      decoration: AppStyles.outlinedSurface(
        color: AppColours.white,
        radius: 19,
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
          contentPadding: EdgeInsets.fromLTRB(16, 12, 8, 8),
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
    return Align(
      alignment: Alignment.centerLeft,
      child: Text(
        text,
        style: const TextStyle(
          color: AppColours.ink,
          fontSize: 20,
          letterSpacing: 0.5,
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
  });

  final bool hasSearchText;
  final String selectedMonth;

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
              : 'No transactions in $selectedMonth',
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
