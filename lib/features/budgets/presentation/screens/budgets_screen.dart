import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../personal_transactions/domain/entities/transaction_category.dart';
import '../../application/budget_providers.dart';
import '../../domain/entities/budget.dart';
import '../extensions/budget_display_extensions.dart';
import '../../../../app/router.dart';
import '../../../../core/domain/value_objects/money.dart';
import '../../application/budget_usage_provider.dart';
import '../../domain/entities/budget_enums.dart';
import '../../../../core/presentation/widgets/responsive_amount_text.dart';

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

class _BudgetCard extends ConsumerWidget {
  const _BudgetCard({
    required this.budget,
    required this.formattedStartDate,
    required this.formattedEndDate,
  });

  final Budget budget;
  final String formattedStartDate;
  final String formattedEndDate;

  Color _statusColour(BuildContext context, BudgetUsageStatus status) {
    return switch (status) {
      BudgetUsageStatus.belowThreshold => Colors.green,
      BudgetUsageStatus.thresholdReached => Colors.orange,
      BudgetUsageStatus.exceeded => Theme.of(context).colorScheme.error,
    };
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final usage = ref.watch(budgetUsageProvider(budget));

    final categoryName = budget.categoryId == null
        ? 'All expenses'
        : PredefinedTransactionCategories.nameFor(budget.categoryId!);

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () {
          context.push(AppRoutes.budgetDetails, extra: budget);
        },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    child: Icon(
                      budget.categoryId == null
                          ? Icons.account_balance_wallet_outlined
                          : Icons.category_outlined,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          budget.name,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 2),
                        Text(categoryName),
                      ],
                    ),
                  ),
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
              const SizedBox(height: 12),
              Text(
                '${budget.periodType.label}: '
                '$formattedStartDate – $formattedEndDate',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 12),
              usage.when(
                loading: () => const LinearProgressIndicator(),
                error: (error, stackTrace) =>
                    const Text('Unable to calculate budget usage.'),
                data: (result) {
                  final spent = Money(minorUnits: result.spentMinor).formatted;

                  final progress = (result.usagePercentage / 100).clamp(
                    0.0,
                    1.0,
                  );

                  final statusColour = _statusColour(context, result.status);

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: ResponsiveAmountText(
                              amount: '$spent spent',
                              maximumWidth: 140,
                              alignment: Alignment.centerLeft,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: ResponsiveAmountText(
                              amount: 'of ${budget.limit.formatted}',
                              maximumWidth: 140,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      LinearProgressIndicator(
                        value: progress,
                        color: statusColour,
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              result.status.label,
                              style: TextStyle(
                                color: statusColour,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          Text('${result.usagePercentage.toStringAsFixed(1)}%'),
                        ],
                      ),
                    ],
                  );
                },
              ),
            ],
          ),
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
