import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../personal_transactions/domain/entities/transaction_category.dart';
import '../../domain/entities/budget.dart';
import '../extensions/budget_display_extensions.dart';
import '../../../../app/router.dart';
import '../../application/budget_controller.dart';
import '../../../../core/domain/value_objects/money.dart';
import '../../application/budget_usage_provider.dart';
import '../../domain/entities/budget_enums.dart';
import '../../../../core/presentation/widgets/responsive_amount_text.dart';

class BudgetDetailsScreen extends ConsumerWidget {
  const BudgetDetailsScreen({required this.budget, super.key});

  final Budget budget;

  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');

    return '$day/$month/${date.year}';
  }

  Color _statusColour(BuildContext context, BudgetUsageStatus status) {
    return switch (status) {
      BudgetUsageStatus.belowThreshold => Colors.green,
      BudgetUsageStatus.thresholdReached => Colors.orange,
      BudgetUsageStatus.exceeded => Theme.of(context).colorScheme.error,
    };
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

  Future<void> _deleteBudget(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete budget?'),
          content: const Text(
            'This budget will be permanently removed. '
            'Your personal transactions will not be deleted.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop(false);
              },
              child: const Text('Keep'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.of(dialogContext).pop(true);
              },
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !context.mounted) {
      return;
    }

    final succeeded = await ref
        .read(budgetControllerProvider.notifier)
        .deleteBudget(budgetId: budget.id);

    if (!context.mounted) {
      return;
    }

    if (succeeded) {
      final messenger = ScaffoldMessenger.of(context);

      Navigator.of(context).pop();

      messenger.showSnackBar(
        const SnackBar(content: Text('Budget deleted successfully.')),
      );
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Unable to delete the budget. Please try again.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controllerState = ref.watch(budgetControllerProvider);
    final isChangingStatus = controllerState.isLoading;
    final usage = ref.watch(budgetUsageProvider(budget));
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
                  ResponsiveAmountText(
                    amount: budget.limit.formatted,
                    maximumWidth: 280,
                    alignment: Alignment.center,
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
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: usage.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (error, stackTrace) => const Text(
                  'Unable to calculate budget usage.',
                  textAlign: TextAlign.center,
                ),
                data: (result) {
                  final spent = Money(minorUnits: result.spentMinor).formatted;

                  final remainingAmount = Money(
                    minorUnits: result.remainingMinor.abs(),
                  ).formatted;

                  final progress = (result.usagePercentage / 100).clamp(
                    0.0,
                    1.0,
                  );

                  final statusColour = _statusColour(context, result.status);

                  final remainingLabel = result.remainingMinor >= 0
                      ? 'Remaining'
                      : 'Over budget by';

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Budget usage',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: _UsageValue(label: 'Spent', value: spent),
                          ),
                          Expanded(
                            child: _UsageValue(
                              label: remainingLabel,
                              value: remainingAmount,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      LinearProgressIndicator(
                        value: progress,
                        minHeight: 8,
                        color: statusColour,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      const SizedBox(height: 10),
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
                          Text(
                            '${result.usagePercentage.toStringAsFixed(1)}%',
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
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
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: isChangingStatus
                ? null
                : () => _deleteBudget(context, ref),
            style: OutlinedButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.error,
            ),
            icon: const Icon(Icons.delete_outline),
            label: const Text('Delete budget'),
          ),
        ],
      ),
    );
  }
}

class _UsageValue extends StatelessWidget {
  const _UsageValue({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 4),
        ResponsiveAmountText(
          amount: value,
          maximumWidth: 140,
          alignment: Alignment.centerLeft,
          style: Theme.of(
            context,
          ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
        ),
      ],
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
