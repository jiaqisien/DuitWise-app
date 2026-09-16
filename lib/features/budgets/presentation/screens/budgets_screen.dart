import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../personal_transactions/domain/entities/transaction_category.dart';
import '../../application/budget_providers.dart';
import '../../domain/entities/budget.dart';
import '../extensions/budget_display_extensions.dart';
import '../../../../app/router.dart';

class BudgetsScreen extends ConsumerWidget {
  const BudgetsScreen({super.key});

  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');

    return '$day/$month/${date.year}';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final budgets = ref.watch(budgetsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Budgets')),
      body: budgets.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => _BudgetErrorView(
          onRetry: () {
            ref.invalidate(budgetsProvider);
          },
        ),
        data: (items) {
          if (items.isEmpty) {
            return const _EmptyBudgetView();
          }

          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(budgetsProvider);
              await ref.read(budgetsProvider.future);
            },
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: items.length,
              separatorBuilder: (context, index) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                return _BudgetCard(
                  budget: items[index],
                  formattedStartDate: _formatDate(items[index].startAt),
                  formattedEndDate: _formatDate(items[index].endAt),
                );
              },
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          context.push(AppRoutes.addBudget);
        },
        icon: const Icon(Icons.add),
        label: const Text('Add budget'),
      ),
    );
  }
}

class _BudgetCard extends StatelessWidget {
  const _BudgetCard({
    required this.budget,
    required this.formattedStartDate,
    required this.formattedEndDate,
  });

  final Budget budget;
  final String formattedStartDate;
  final String formattedEndDate;

  @override
  Widget build(BuildContext context) {
    final categoryName = budget.categoryId == null
        ? 'All expenses'
        : PredefinedTransactionCategories.nameFor(budget.categoryId!);

    return Card(
      child: ListTile(
        onTap: () {
          context.push(AppRoutes.budgetDetails, extra: budget);
        },
        leading: CircleAvatar(
          child: Icon(
            budget.categoryId == null
                ? Icons.account_balance_wallet_outlined
                : Icons.category_outlined,
          ),
        ),
        title: Text(budget.name),
        subtitle: Text(
          '$categoryName\n'
          '${budget.periodType.label}: '
          '$formattedStartDate – $formattedEndDate\n'
          'Alert at ${budget.alertThresholdPercentage}%',
        ),
        isThreeLine: true,
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              budget.limit.formatted,
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(
              budget.active ? 'Active' : 'Paused',
              style: TextStyle(
                color: budget.active
                    ? Colors.green
                    : Theme.of(context).colorScheme.outline,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyBudgetView extends StatelessWidget {
  const _EmptyBudgetView();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.account_balance_wallet_outlined,
              size: 64,
              color: Theme.of(context).colorScheme.outline,
            ),
            const SizedBox(height: 16),
            Text(
              'No budgets yet',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            const Text(
              'Create a budget to monitor your spending.',
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _BudgetErrorView extends StatelessWidget {
  const _BudgetErrorView({required this.onRetry});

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
            const Text('Unable to load budgets.', textAlign: TextAlign.center),
            const SizedBox(height: 16),
            OutlinedButton(onPressed: onRetry, child: const Text('Try again')),
          ],
        ),
      ),
    );
  }
}
