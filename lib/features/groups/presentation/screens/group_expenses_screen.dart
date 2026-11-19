import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/app_colours.dart';
import '../../../../app/app_styles.dart';
import '../../../../core/presentation/widgets/app_form_field_shadow.dart';
import '../../../../core/presentation/widgets/app_page_scaffold.dart';
import '../../application/group_expense_providers.dart';
import '../../application/group_providers.dart';
import '../../domain/entities/expense_group.dart';
import '../../domain/entities/group_expense.dart';
import '../../domain/entities/group_member.dart';
import '../widgets/group_expense_list_tile.dart';

class GroupExpensesScreen extends ConsumerStatefulWidget {
  const GroupExpensesScreen({required this.group, super.key});

  final ExpenseGroup group;

  @override
  ConsumerState<GroupExpensesScreen> createState() {
    return _GroupExpensesScreenState();
  }
}

class _GroupExpensesScreenState extends ConsumerState<GroupExpensesScreen> {
  final TextEditingController _searchController = TextEditingController();

  String _searchQuery = '';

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

  List<GroupExpense> _filterExpenses(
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

          return title.contains(query) || payerName.contains(query);
        })
        .toList(growable: false);
  }

  void _clearSearch() {
    _searchController.clear();

    setState(() {
      _searchQuery = '';
    });
  }

  Widget _buildHeader({required int totalCount, required int visibleCount}) {
    final hasSearch = _searchQuery.trim().isNotEmpty;

    return Container(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
      decoration: AppStyles.outlinedSurface(
        color: AppColours.signInYellow,
        radius: 19,
      ),
      child: Row(
        children: [
          const Expanded(
            child: Text(
              'All shared expenses',
              style: TextStyle(
                fontFamily: 'Farsan',
                color: AppColours.ink,
                fontSize: 20,
                letterSpacing: 0.6,
              ),
            ),
          ),
          Text(
            hasSearch ? '$visibleCount of $totalCount' : '$totalCount',
            style: const TextStyle(
              fontFamily: 'Farsan',
              color: AppColours.ink,
              fontSize: 20,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchField() {
    return AppFormFieldShadow(
      child: TextField(
        controller: _searchController,
        textInputAction: TextInputAction.search,
        style: const TextStyle(
          fontFamily: 'Farsan',
          color: AppColours.ink,
          fontSize: 19,
          letterSpacing: 0.4,
        ),
        decoration: AppStyles.formFieldDecoration(
          labelText: 'Search expenses',
          suffixIcon: _searchQuery.isEmpty
              ? const Icon(
                  Icons.search_rounded,
                  color: AppColours.ink,
                  size: 21,
                )
              : IconButton(
                  tooltip: 'Clear search',
                  onPressed: _clearSearch,
                  icon: const Icon(
                    Icons.close_rounded,
                    color: AppColours.ink,
                    size: 21,
                  ),
                ),
        ),
        onChanged: (value) {
          setState(() {
            _searchQuery = value;
          });
        },
      ),
    );
  }

  Widget _buildNoMatchesMessage() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 30, 20, 30),
      decoration: AppStyles.outlinedSurface(
        color: AppColours.white,
        radius: 19,
      ),
      child: const Column(
        children: [
          Icon(Icons.search_off_rounded, color: AppColours.mutedText, size: 36),
          SizedBox(height: 8),
          Text(
            'No matching expenses.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Farsan',
              color: AppColours.mutedText,
              fontSize: 20,
            ),
          ),
          SizedBox(height: 3),
          Text(
            'Try another expense title or payer name.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Farsan',
              color: AppColours.mutedText,
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoadingState() {
    return const Center(
      child: CircularProgressIndicator(
        color: AppColours.signInYellow,
        strokeWidth: 3,
      ),
    );
  }

  Widget _buildErrorState(Object error, StackTrace stackTrace) {
    debugPrint('Group expenses error: $error');
    debugPrintStack(
      label: 'Group expenses stack trace',
      stackTrace: stackTrace,
    );

    return ListView(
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
    );
  }

  Widget _buildEmptyState() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 70, 24, 40),
      children: const [
        Icon(
          Icons.receipt_long_outlined,
          color: AppColours.mutedText,
          size: 38,
        ),
        SizedBox(height: 10),
        Text(
          'No group expenses yet.',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: 'Farsan',
            color: AppColours.mutedText,
            fontSize: 20,
          ),
        ),
      ],
    );
  }

  Widget _buildExpenseList(
    List<GroupExpense> expenses,
    List<GroupMember> members,
  ) {
    final filteredExpenses = _filterExpenses(expenses, members);

    final hasMatches = filteredExpenses.isNotEmpty;
    final itemCount = hasMatches ? filteredExpenses.length + 2 : 3;

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 40),
      itemCount: itemCount,
      separatorBuilder: (context, index) {
        if (index == 0) {
          return const SizedBox(height: 25);
        }

        return const SizedBox(height: 20);
      },
      itemBuilder: (context, index) {
        if (index == 0) {
          return _buildHeader(
            totalCount: expenses.length,
            visibleCount: filteredExpenses.length,
          );
        }

        if (index == 1) {
          return _buildSearchField();
        }

        if (!hasMatches) {
          return _buildNoMatchesMessage();
        }

        final expense = filteredExpenses[index - 2];

        return Container(
          decoration: AppStyles.outlinedSurface(
            color: AppColours.white,
            radius: 19,
          ),
          child: GroupExpenseListTile(
            expense: expense,
            payerName: _payerName(members, expense.payerId),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final expensesValue = ref.watch(groupExpensesProvider(widget.group.id));

    final members =
        ref.watch(groupMembersProvider(widget.group.id)).value ??
        const <GroupMember>[];

    return AppPageScaffold(
      title: 'Group expenses',
      onBack: () => context.pop(),
      child: expensesValue.when(
        loading: _buildLoadingState,
        error: _buildErrorState,
        data: (expenses) {
          if (expenses.isEmpty) {
            return _buildEmptyState();
          }

          return _buildExpenseList(expenses, members);
        },
      ),
    );
  }
}
