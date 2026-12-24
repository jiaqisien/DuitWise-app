// This screen lists group expenses and provides search and date filters.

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
import '../../application/group_expense_providers.dart';
import '../../application/group_providers.dart';
import '../../domain/entities/expense_group.dart';
import '../../domain/entities/group_expense.dart';
import '../../domain/entities/group_member.dart';
import '../widgets/group_expense_list_tile.dart';
import 'group_expense_details_screen.dart';

class GroupExpensesScreen extends ConsumerStatefulWidget {
  const GroupExpensesScreen({
    required this.group,
    this.embedded = false,
    super.key,
  });

  final ExpenseGroup group;
  final bool embedded;

  @override
  ConsumerState<GroupExpensesScreen> createState() {
    return _GroupExpensesScreenState();
  }
}

class _GroupExpensesScreenState extends ConsumerState<GroupExpensesScreen> {
  final TextEditingController _searchController = TextEditingController();

  late int _selectedMonth;
  late int _selectedYear;

  String _searchQuery = '';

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

  String _payerName(List<GroupMember> members, String payerId) {
    for (final member in members) {
      if (member.userId == payerId) {
        return member.displayNameSnapshot;
      }
    }

    return 'Group member';
  }

  String _formatDateHeading(DateTime date) {
    return '${_monthNames[date.month - 1]} ${date.day}, ${date.year}';
  }

  List<int> _availableYears(List<GroupExpense> expenses) {
    final years = expenses.map((expense) => expense.occurredAt.year).toSet();

    years.add(DateTime.now().year);
    years.add(_selectedYear);

    return years.toList()..sort((first, second) => second.compareTo(first));
  }

  List<GroupExpense> _expensesForSelectedPeriod(List<GroupExpense> expenses) {
    final filtered = expenses.where((expense) {
      return expense.occurredAt.month == _selectedMonth &&
          expense.occurredAt.year == _selectedYear;
    }).toList();

    filtered.sort(
      (first, second) => second.occurredAt.compareTo(first.occurredAt),
    );

    return filtered;
  }

  List<GroupExpense> _filterBySearch(
    List<GroupExpense> expenses,
    List<GroupMember> members,
  ) {
    final query = _searchQuery.trim().toLowerCase();

    if (query.isEmpty) {
      return expenses;
    }

    return expenses
        .where((expense) {
          final payerName = _payerName(members, expense.payerId).toLowerCase();

          final title = expense.title.toLowerCase();

          final amount = Money(
            minorUnits: expense.totalMinor,
            currency: expense.currency,
          ).formatted.toLowerCase();

          return title.contains(query) ||
              payerName.contains(query) ||
              amount.contains(query);
        })
        .toList(growable: false);
  }

  Map<DateTime, List<GroupExpense>> _groupExpensesByDate(
    List<GroupExpense> expenses,
  ) {
    final groupedExpenses = <DateTime, List<GroupExpense>>{};

    for (final expense in expenses) {
      final date = DateTime(
        expense.occurredAt.year,
        expense.occurredAt.month,
        expense.occurredAt.day,
      );

      groupedExpenses.putIfAbsent(date, () => <GroupExpense>[]);
      groupedExpenses[date]!.add(expense);
    }

    return groupedExpenses;
  }

  int _monthlyTotal(List<GroupExpense> expenses) {
    return expenses.fold<int>(
      0,
      (total, expense) => total + expense.totalMinor,
    );
  }

  void _clearSearch() {
    _searchController.clear();

    setState(() {
      _searchQuery = '';
    });
  }

  Future<void> _refreshExpenses() async {
    ref.invalidate(groupExpensesProvider(widget.group.id));

    await ref.read(groupExpensesProvider(widget.group.id).future);
  }

  Future<void> _openExpenseForm() async {
    await context.push<bool>(AppRoutes.addGroupExpense, extra: widget.group);
  }

  Future<void> _openExpenseDetails(GroupExpense expense) async {
    await context.push<void>(
      AppRoutes.groupExpenseDetails,
      extra: GroupExpenseDetailsArguments(
        group: widget.group,
        expenseId: expense.id,
      ),
    );
  }

  Widget _buildSearchField() {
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
        controller: _searchController,
        textInputAction: TextInputAction.search,
        style: const TextStyle(
          color: AppColours.ink,
          fontSize: 15,
          letterSpacing: 0.5,
        ),
        decoration: InputDecoration(
          hintText: 'Search expenses',
          hintStyle: const TextStyle(
            color: AppColours.mutedText,
            fontSize: 15,
            letterSpacing: 0.5,
          ),
          suffixIcon: _searchQuery.isEmpty
              ? const Icon(Icons.search, color: AppColours.ink, size: 20)
              : IconButton(
                  tooltip: 'Clear search',
                  onPressed: _clearSearch,
                  padding: EdgeInsets.zero,
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(
                    Icons.close_rounded,
                    color: AppColours.ink,
                    size: 20,
                  ),
                ),
          filled: false,
          isDense: true,
          contentPadding: const EdgeInsets.fromLTRB(16, 15, 8, 6),
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
        ),
        onChanged: (value) {
          setState(() {
            _searchQuery = value;
          });
        },
      ),
    );
  }

  Widget _buildMonthlySummary({
    required int monthlyCount,
    required int visibleCount,
    required int totalMinor,
  }) {
    final formattedTotal = Money(
      minorUnits: totalMinor,
      currency: widget.group.defaultCurrency,
    ).formatted;

    final hasSearch = _searchQuery.trim().isNotEmpty;

    final countText = hasSearch
        ? '$visibleCount of $monthlyCount expenses'
        : '$monthlyCount expense${monthlyCount == 1 ? '' : 's'}';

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
            amount: '$formattedTotal total',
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

  Widget _buildEmptyList({required bool hasMonthlyExpenses}) {
    final hasSearch = _searchQuery.trim().isNotEmpty;

    final title = hasSearch && hasMonthlyExpenses
        ? 'No matching expenses.'
        : 'No expenses in ${_monthNames[_selectedMonth - 1]} $_selectedYear.';

    final message = hasSearch && hasMonthlyExpenses
        ? 'Try another expense title, payer name, or amount.'
        : null;

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(24, 80, 24, 30),
      children: [
        Icon(
          hasSearch && hasMonthlyExpenses
              ? Icons.search_off_rounded
              : Icons.receipt_long_outlined,
          color: AppColours.mutedText,
          size: 38,
        ),
        const SizedBox(height: 10),
        Text(
          title,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontFamily: 'Farsan',
            color: AppColours.mutedText,
            fontSize: 20,
          ),
        ),
        if (message != null) ...[
          const SizedBox(height: 4),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: 'Farsan',
              color: AppColours.mutedText,
              fontSize: 16,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildExpenseList(
    List<GroupExpense> expenses,
    List<GroupMember> members,
  ) {
    final groupedExpenses = _groupExpensesByDate(expenses);
    final rows = <Object>[];

    for (final entry in groupedExpenses.entries) {
      rows.add(entry.key);
      rows.addAll(entry.value);
    }

    return RefreshIndicator(
      color: AppColours.ink,
      backgroundColor: AppColours.signInYellow,
      onRefresh: _refreshExpenses,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(17, 0, 17, 16),
        itemCount: rows.length,
        itemBuilder: (context, index) {
          final row = rows[index];

          if (row is DateTime) {
            return Padding(
              padding: EdgeInsets.only(top: index == 0 ? 8 : 9, bottom: 10),
              child: Text(
                _formatDateHeading(row),
                style: const TextStyle(
                  fontFamily: 'Farsan',
                  color: AppColours.ink,
                  fontSize: 20,
                  letterSpacing: 0.5,
                ),
              ),
            );
          }

          final expense = row as GroupExpense;

          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Container(
              clipBehavior: Clip.antiAlias,
              decoration: AppStyles.outlinedSurface(
                color: AppColours.white,
                radius: 19,
              ),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () => _openExpenseDetails(expense),
                  borderRadius: BorderRadius.circular(19),
                  child: GroupExpenseListTile(
                    expense: expense,
                    payerName: _payerName(members, expense.payerId),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildLoadedContent(
    List<GroupExpense> expenses,
    List<GroupMember> members,
  ) {
    final monthlyExpenses = _expensesForSelectedPeriod(expenses);
    final visibleExpenses = _filterBySearch(monthlyExpenses, members);
    final availableYears = _availableYears(expenses);

    return Column(
      children: [
        _MonthSelector(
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
              Expanded(child: _buildSearchField()),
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
        _buildMonthlySummary(
          monthlyCount: monthlyExpenses.length,
          visibleCount: visibleExpenses.length,
          totalMinor: _monthlyTotal(monthlyExpenses),
        ),
        const Divider(height: 1, thickness: 1, color: AppColours.progressTrack),
        Expanded(
          child: RefreshIndicator(
            color: AppColours.ink,
            backgroundColor: AppColours.signInYellow,
            onRefresh: _refreshExpenses,
            child: visibleExpenses.isEmpty
                ? _buildEmptyList(
                    hasMonthlyExpenses: monthlyExpenses.isNotEmpty,
                  )
                : _buildExpenseList(visibleExpenses, members),
          ),
        ),
        _AddExpenseAction(onPressed: _openExpenseForm),
      ],
    );
  }

  Widget _buildLoadingState() {
    return Column(
      children: [
        const Expanded(
          child: Center(
            child: CircularProgressIndicator(
              color: AppColours.signInYellow,
              strokeWidth: 3,
            ),
          ),
        ),
        _AddExpenseAction(onPressed: _openExpenseForm),
      ],
    );
  }

  Widget _buildErrorState(Object error, StackTrace stackTrace) {
    debugPrint('Group expenses error: $error');

    debugPrintStack(
      label: 'Group expenses stack trace',
      stackTrace: stackTrace,
    );

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(24, 60, 24, 40),
            children: [
              const Icon(
                Icons.error_outline_rounded,
                color: AppColours.deleteRed,
                size: 38,
              ),
              const SizedBox(height: 10),
              const Text(
                'Unable to load group expenses.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Farsan',
                  color: AppColours.ink,
                  fontSize: 20,
                ),
              ),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: () {
                  ref.invalidate(groupExpensesProvider(widget.group.id));
                },
                style: AppStyles.neutralActionButton,
                icon: const Icon(Icons.refresh_rounded, size: 17),
                label: const Text('Try again'),
              ),
            ],
          ),
        ),
        _AddExpenseAction(onPressed: _openExpenseForm),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final expensesValue = ref.watch(groupExpensesProvider(widget.group.id));

    final members =
        ref.watch(groupMembersProvider(widget.group.id)).value ??
        const <GroupMember>[];

    final content = expensesValue.when(
      loading: _buildLoadingState,
      error: _buildErrorState,
      data: (expenses) {
        return _buildLoadedContent(expenses, members);
      },
    );

    if (widget.embedded) {
      return content;
    }

    return AppPageScaffold(
      title: 'Group expenses',
      onBack: () => context.pop(),
      child: content,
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

class _MonthSelector extends StatefulWidget {
  const _MonthSelector({
    required this.selectedMonth,
    required this.monthNames,
    required this.onMonthSelected,
  });

  final int selectedMonth;
  final List<String> monthNames;
  final ValueChanged<int> onMonthSelected;

  @override
  State<_MonthSelector> createState() {
    return _MonthSelectorState();
  }
}

class _MonthSelectorState extends State<_MonthSelector> {
  late final ScrollController _scrollController;
  late final List<GlobalKey> _monthKeys;

  @override
  void initState() {
    super.initState();

    _scrollController = ScrollController();

    _monthKeys = List.generate(
      widget.monthNames.length,
      (index) => GlobalKey(),
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _revealSelectedMonth();
    });
  }

  @override
  void didUpdateWidget(covariant _MonthSelector oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.selectedMonth != widget.selectedMonth) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _revealSelectedMonth();
      });
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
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

    final targetOffset = (_scrollController.offset + distance)
        .clamp(position.minScrollExtent, position.maxScrollExtent)
        .toDouble();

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
            onPressed: () => _scrollMonths(-140),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints.tightFor(width: 32, height: 38),
            splashRadius: 18,
            icon: const Icon(Icons.chevron_left, size: 23),
            color: AppColours.ink,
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
                            fontFamily: 'Farsan',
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
            onPressed: () => _scrollMonths(140),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints.tightFor(width: 32, height: 38),
            splashRadius: 18,
            icon: const Icon(Icons.chevron_right, size: 23),
            color: AppColours.ink,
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

class _AddExpenseAction extends StatelessWidget {
  const _AddExpenseAction({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(17, 11, 17, 14),
      decoration: const BoxDecoration(
        color: AppColours.background,
        border: Border(
          top: BorderSide(color: AppColours.progressTrack, width: 1),
        ),
      ),
      child: OutlinedButton.icon(
        onPressed: onPressed,
        style: AppStyles.successActionButton,
        icon: const Icon(Icons.add_rounded, size: 19),
        label: const Text('Add group expense'),
      ),
    );
  }
}
