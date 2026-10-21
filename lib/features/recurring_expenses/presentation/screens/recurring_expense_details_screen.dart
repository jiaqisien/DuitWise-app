import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../personal_transactions/domain/entities/transaction_category.dart';
import '../../../personal_transactions/presentation/extensions/personal_transaction_display_extensions.dart';
import '../../../personal_transactions/presentation/icons/transaction_category_icons.dart';
import '../../domain/entities/recurring_expense.dart';
import '../extensions/recurring_frequency_display.dart';
import '../../../../app/router.dart';
import '../../application/recurring_expense_controller.dart';
import '../../../../core/presentation/widgets/responsive_amount_text.dart';

class RecurringExpenseDetailsScreen extends ConsumerWidget {
  const RecurringExpenseDetailsScreen({
    required this.recurringExpense,
    super.key,
  });

  final RecurringExpense recurringExpense;

  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');

    return '$day/$month/${date.year}';
  }

  Future<void> _editRecurringExpense(BuildContext context) async {
    final updated = await context.push<bool>(
      AppRoutes.editRecurringExpense,
      extra: recurringExpense,
    );

    if (updated == true && context.mounted) {
      Navigator.of(context).pop();
    }
  }

  Future<void> _changeActiveStatus(BuildContext context, WidgetRef ref) async {
    final newActiveStatus = !recurringExpense.active;

    final succeeded = await ref
        .read(recurringExpenseControllerProvider.notifier)
        .setRecurringExpenseActive(
          recurringExpenseId: recurringExpense.id,
          active: newActiveStatus,
        );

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
                ? 'Recurring expense resumed.'
                : 'Recurring expense paused.',
          ),
        ),
      );
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          newActiveStatus
              ? 'Unable to resume the schedule. Check its end date.'
              : 'Unable to pause the schedule. Please try again.',
        ),
      ),
    );
  }

  Future<void> _deleteRecurringExpense(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete recurring expense?'),
          content: const Text(
            'This recurring expense schedule will be permanently removed.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Keep'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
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
        .read(recurringExpenseControllerProvider.notifier)
        .deleteRecurringExpense(recurringExpenseId: recurringExpense.id);

    if (!context.mounted) {
      return;
    }

    if (succeeded) {
      final messenger = ScaffoldMessenger.of(context);

      Navigator.of(context).pop();

      messenger.showSnackBar(
        const SnackBar(
          content: Text('Recurring expense deleted successfully.'),
        ),
      );
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Unable to delete the recurring expense. Please try again.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controllerState = ref.watch(recurringExpenseControllerProvider);
    final isChangingStatus = controllerState.isLoading;
    final categoryName = PredefinedTransactionCategories.nameFor(
      recurringExpense.categoryId,
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Recurring expense details')),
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
                      TransactionCategoryIcons.forCategory(
                        recurringExpense.categoryId,
                      ),
                      size: 30,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    recurringExpense.title,
                    style: Theme.of(context).textTheme.titleLarge,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  ResponsiveAmountText(
                    amount: recurringExpense.amount.formatted,
                    maximumWidth: 280,
                    alignment: Alignment.center,
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Chip(
                    label: Text(recurringExpense.active ? 'Active' : 'Paused'),
                    avatar: Icon(
                      recurringExpense.active
                          ? Icons.check_circle_outline
                          : Icons.pause_circle_outline,
                    ),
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
                  label: 'Category',
                  value: categoryName,
                ),
                const Divider(height: 1),
                _DetailTile(
                  icon: Icons.payment_outlined,
                  label: 'Payment method',
                  value: recurringExpense.paymentMethod.label,
                ),
                const Divider(height: 1),
                _DetailTile(
                  icon: Icons.repeat,
                  label: 'Repeat schedule',
                  value: recurringExpense.frequency.description(
                    recurringExpense.interval,
                  ),
                ),
                const Divider(height: 1),
                _DetailTile(
                  icon: Icons.calendar_today_outlined,
                  label: 'Next due date',
                  value: _formatDate(recurringExpense.nextDueAt),
                ),
                const Divider(height: 1),
                _DetailTile(
                  icon: Icons.notifications_outlined,
                  label: 'Reminder',
                  value: recurringExpense.reminderDaysBefore == 0
                      ? 'On the due date'
                      : '${recurringExpense.reminderDaysBefore} '
                            'day(s) before',
                ),
                const Divider(height: 1),
                _DetailTile(
                  icon: Icons.event_busy_outlined,
                  label: 'End date',
                  value: recurringExpense.endAt == null
                      ? 'No end date'
                      : _formatDate(recurringExpense.endAt!),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: isChangingStatus
                ? null
                : () => _editRecurringExpense(context),
            icon: const Icon(Icons.edit_outlined),
            label: const Text('Edit recurring expense'),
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
                    recurringExpense.active
                        ? Icons.pause_outlined
                        : Icons.play_arrow_outlined,
                  ),
            label: Text(
              isChangingStatus
                  ? 'Updating...'
                  : recurringExpense.active
                  ? 'Pause schedule'
                  : 'Resume schedule',
            ),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: isChangingStatus
                ? null
                : () => _deleteRecurringExpense(context, ref),
            style: OutlinedButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.error,
            ),
            icon: const Icon(Icons.delete_outline),
            label: const Text('Delete recurring expense'),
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
