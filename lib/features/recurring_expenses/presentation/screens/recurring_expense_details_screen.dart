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
import '../../../../app/app_colours.dart';
import '../../../../app/app_styles.dart';
import '../../../../core/presentation/widgets/app_page_scaffold.dart';
import '../../../../core/presentation/widgets/app_detail_row.dart';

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

    return AppPageScaffold(
      title: 'Recurring expenses details',
      onBack: () => context.pop(),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(33, 30, 20, 40),
        children: [
          _RecurringExpenseSummaryCard(recurringExpense: recurringExpense),
          const SizedBox(height: 14),
          _RecurringExpenseInformationCard(
            recurringExpense: recurringExpense,
            categoryName: categoryName,
            formattedNextDueDate: _formatDate(recurringExpense.nextDueAt),
            formattedEndDate: recurringExpense.endAt == null
                ? 'No end date'
                : _formatDate(recurringExpense.endAt!),
          ),
          const SizedBox(height: 34),
          FilledButton.icon(
            onPressed: isChangingStatus
                ? null
                : () => _editRecurringExpense(context),
            style: AppStyles.primaryActionButton,
            icon: const Icon(Icons.edit_outlined, size: 17),
            label: const Text('Edit recurring expense'),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: isChangingStatus
                ? null
                : () => _changeActiveStatus(context, ref),
            style: AppStyles.neutralActionButton,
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
                    size: 17,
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
            style: AppStyles.destructiveActionButton,
            icon: const Icon(Icons.delete_outline, size: 17),
            label: const Text('Delete recurring expense'),
          ),
        ],
      ),
    );
  }
}

class _RecurringExpenseSummaryCard extends StatelessWidget {
  const _RecurringExpenseSummaryCard({required this.recurringExpense});

  final RecurringExpense recurringExpense;

  @override
  Widget build(BuildContext context) {
    final statusColour = recurringExpense.active
        ? AppColours.activeGreen
        : AppColours.ink;

    return Container(
      constraints: const BoxConstraints(minHeight: 142),
      decoration: AppStyles.outlinedSurface(
        color: AppColours.white,
        radius: 19,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: const BoxDecoration(
                color: AppColours.paleYellow,
                shape: BoxShape.circle,
              ),
              child: Icon(
                TransactionCategoryIcons.forCategory(
                  recurringExpense.categoryId,
                ),
                color: AppColours.ink,
                size: 19,
              ),
            ),
            const SizedBox(height: 7),
            Text(
              recurringExpense.title,
              softWrap: true,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: 'Farsan',
                color: AppColours.ink,
                fontSize: 25,
                height: 1,
                letterSpacing: 0.7,
              ),
            ),
            const SizedBox(height: 5),
            ResponsiveAmountText(
              amount: recurringExpense.amount.formatted,
              maximumWidth: 280,
              alignment: Alignment.center,
              style: const TextStyle(
                fontFamily: 'Farsan',
                color: AppColours.ink,
                fontSize: 20,
                height: 1,
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
              decoration: BoxDecoration(
                color: AppColours.white,
                border: Border.all(color: statusColour, width: 1),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    recurringExpense.active
                        ? Icons.check
                        : Icons.pause_outlined,
                    color: statusColour,
                    size: 14,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    recurringExpense.active ? 'Active' : 'Paused',
                    style: TextStyle(
                      fontFamily: 'Farsan',
                      color: statusColour,
                      fontSize: 15,
                      height: 1,
                      letterSpacing: 0.5,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RecurringExpenseInformationCard extends StatelessWidget {
  const _RecurringExpenseInformationCard({
    required this.recurringExpense,
    required this.categoryName,
    required this.formattedNextDueDate,
    required this.formattedEndDate,
  });

  final RecurringExpense recurringExpense;
  final String categoryName;
  final String formattedNextDueDate;
  final String formattedEndDate;

  @override
  Widget build(BuildContext context) {
    final reminder = recurringExpense.reminderDaysBefore == 0
        ? 'On the due date'
        : '${recurringExpense.reminderDaysBefore} day(s) before';

    return Container(
      decoration: AppStyles.outlinedSurface(
        color: AppColours.white,
        radius: 19,
      ),
      child: Column(
        children: [
          AppDetailRow(
            icon: Icons.category_outlined,
            label: 'Category',
            value: categoryName,
          ),
          const Divider(
            height: 1,
            thickness: 1,
            color: AppColours.progressTrack,
          ),
          AppDetailRow(
            icon: Icons.payment_outlined,
            label: 'Payment method',
            value: recurringExpense.paymentMethod.label,
          ),
          const Divider(
            height: 1,
            thickness: 1,
            color: AppColours.progressTrack,
          ),
          AppDetailRow(
            icon: Icons.repeat,
            label: 'Repeat schedule',
            value: recurringExpense.frequency.description(
              recurringExpense.interval,
            ),
          ),
          const Divider(
            height: 1,
            thickness: 1,
            color: AppColours.progressTrack,
          ),
          AppDetailRow(
            icon: Icons.calendar_today_outlined,
            label: 'Next due date',
            value: formattedNextDueDate,
          ),
          const Divider(
            height: 1,
            thickness: 1,
            color: AppColours.progressTrack,
          ),
          AppDetailRow(
            icon: Icons.notifications_outlined,
            label: 'Reminder',
            value: reminder,
          ),
          const Divider(
            height: 1,
            thickness: 1,
            color: AppColours.progressTrack,
          ),
          AppDetailRow(
            icon: Icons.event_busy_outlined,
            label: 'End date',
            value: formattedEndDate,
          ),
        ],
      ),
    );
  }
}
