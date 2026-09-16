import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../personal_transactions/domain/entities/transaction_category.dart';
import '../../domain/entities/budget.dart';
import '../extensions/budget_display_extensions.dart';
import '../../../../app/router.dart';
import '../../application/budget_controller.dart';

class BudgetDetailsScreen extends ConsumerWidget {
  const BudgetDetailsScreen({required this.budget, super.key});

  final Budget budget;

  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');

    return '$day/$month/${date.year}';
  }

  Future<void> _editBudget(BuildContext context) async {
    final updated = await context.push<bool>(
      AppRoutes.editBudget,
      extra: budget,
    );

    if (updated == true && context.mounted) {
      Navigator.of(context).pop();
    }
  }

  Future<void> _changeActiveStatus(BuildContext context, WidgetRef ref) async {
    final newActiveStatus = !budget.active;

    final succeeded = await ref
        .read(budgetControllerProvider.notifier)
        .setBudgetActive(budgetId: budget.id, active: newActiveStatus);

    if (!context.mounted) {
      return;
    }

    if (succeeded) {
      final messenger = ScaffoldMessenger.of(context);

      Navigator.of(context).pop();

      messenger.showSnackBar(
        SnackBar(
          content: Text(
            newActiveStatus
                ? 'Budget resumed successfully.'
                : 'Budget paused successfully.',
          ),
        ),
      );
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Unable to update the budget status. Please try again.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controllerState = ref.watch(budgetControllerProvider);
    final isChangingStatus = controllerState.isLoading;
    final categoryName = budget.categoryId == null
        ? 'All expenses'
        : PredefinedTransactionCategories.nameFor(budget.categoryId!);

    return Scaffold(
      appBar: AppBar(title: const Text('Budget details')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 28,
                    child: Icon(
                      budget.categoryId == null
                          ? Icons.account_balance_wallet_outlined
                          : Icons.category_outlined,
                      size: 30,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    budget.name,
                    style: Theme.of(context).textTheme.titleLarge,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    budget.limit.formatted,
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Chip(
                    avatar: Icon(
                      budget.active
                          ? Icons.check_circle_outline
                          : Icons.pause_circle_outline,
                    ),
                    label: Text(budget.active ? 'Active' : 'Paused'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Column(
              children: [
                _DetailTile(
                  icon: Icons.category_outlined,
                  label: 'Budget category',
                  value: categoryName,
                ),
                const Divider(height: 1),
                _DetailTile(
                  icon: Icons.calendar_view_month_outlined,
                  label: 'Budget period',
                  value: budget.periodType.label,
                ),
                const Divider(height: 1),
                _DetailTile(
                  icon: Icons.date_range_outlined,
                  label: 'Start date',
                  value: _formatDate(budget.startAt),
                ),
                const Divider(height: 1),
                _DetailTile(
                  icon: Icons.event_available_outlined,
                  label: 'End date',
                  value: _formatDate(budget.endAt),
                ),
                const Divider(height: 1),
                _DetailTile(
                  icon: Icons.notifications_outlined,
                  label: 'Alert threshold',
                  value: '${budget.alertThresholdPercentage}%',
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: isChangingStatus ? null : () => _editBudget(context),
            icon: const Icon(Icons.edit_outlined),
            label: const Text('Edit budget'),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: isChangingStatus
                ? null
                : () => _changeActiveStatus(context, ref),
            icon: isChangingStatus
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Icon(
                    budget.active
                        ? Icons.pause_outlined
                        : Icons.play_arrow_outlined,
                  ),
            label: Text(
              isChangingStatus
                  ? 'Updating...'
                  : budget.active
                  ? 'Pause budget'
                  : 'Resume budget',
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailTile extends StatelessWidget {
  const _DetailTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon),
      title: Text(label),
      subtitle: Text(value),
    );
  }
}
