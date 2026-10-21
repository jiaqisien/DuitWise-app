import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router.dart';
import '../../../personal_transactions/domain/entities/transaction_category.dart';
import '../../../personal_transactions/presentation/icons/transaction_category_icons.dart';
import '../../application/recurring_expense_providers.dart';
import '../../domain/entities/recurring_expense.dart';
import '../extensions/recurring_frequency_display.dart';
import '../../../../core/presentation/widgets/responsive_amount_text.dart';

class RecurringExpensesScreen extends ConsumerWidget {
  const RecurringExpensesScreen({super.key});

  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');

    return '$day/$month/${date.year}';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recurringExpenses = ref.watch(recurringExpensesProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Recurring expenses')),
      body: recurringExpenses.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => _ErrorView(
          onRetry: () {
            ref.invalidate(recurringExpensesProvider);
          },
        ),
        data: (items) {
          if (items.isEmpty) {
            return const _EmptyRecurringExpenseView();
          }

          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(recurringExpensesProvider);
              await ref.read(recurringExpensesProvider.future);
            },
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: items.length,
              separatorBuilder: (context, index) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                return _RecurringExpenseCard(
                  recurringExpense: items[index],
                  formattedDueDate: _formatDate(items[index].nextDueAt),
                );
              },
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          context.push(AppRoutes.addRecurringExpense);
        },
        icon: const Icon(Icons.add),
        label: const Text('Add schedule'),
      ),
    );
  }
}

class _RecurringExpenseCard extends StatelessWidget {
  const _RecurringExpenseCard({
    required this.recurringExpense,
    required this.formattedDueDate,
  });

  final RecurringExpense recurringExpense;
  final String formattedDueDate;

  @override
  Widget build(BuildContext context) {
    final categoryName = PredefinedTransactionCategories.nameFor(
      recurringExpense.categoryId,
    );

    return Card(
      child: ListTile(
        onTap: () {
          context.push(
            AppRoutes.recurringExpenseDetails,
            extra: recurringExpense,
          );
        },
        leading: CircleAvatar(
          child: Icon(
            TransactionCategoryIcons.forCategory(recurringExpense.categoryId),
          ),
        ),
        title: Text(recurringExpense.title),
        subtitle: Text(
          '$categoryName\n'
          '${recurringExpense.frequency.description(recurringExpense.interval)}'
          ' • Due $formattedDueDate',
        ),
        isThreeLine: true,
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            ResponsiveAmountText(
              amount: recurringExpense.amount.formatted,
              maximumWidth: 95,
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(
              recurringExpense.active ? 'Active' : 'Paused',
              style: TextStyle(
                color: recurringExpense.active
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

class _EmptyRecurringExpenseView extends StatelessWidget {
  const _EmptyRecurringExpenseView();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.event_repeat_outlined,
              size: 64,
              color: Theme.of(context).colorScheme.outline,
            ),
            const SizedBox(height: 16),
            Text(
              'No recurring expenses yet',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            const Text(
              'Create a schedule for expenses that repeat regularly.',
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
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
              'Unable to load recurring expenses.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            OutlinedButton(onPressed: onRetry, child: const Text('Try again')),
          ],
        ),
      ),
    );
  }
}
