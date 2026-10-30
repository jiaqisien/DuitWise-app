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
import '../../../../app/app_colours.dart';
import '../../../../app/app_styles.dart';
import '../../../../core/presentation/widgets/app_page_scaffold.dart';
import '../../../../core/presentation/widgets/app_detail_row.dart';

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
    final categoryName = budget.categoryId == null
        ? 'All expenses'
        : PredefinedTransactionCategories.nameFor(budget.categoryId!);

    return AppPageScaffold(
      title: 'Budget details',
      onBack: () => context.pop(),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(33, 30, 20, 40),
        children: [
          _BudgetSummaryCard(budget: budget),
          const SizedBox(height: 14),
          _BudgetInformationCard(
            budget: budget,
            categoryName: categoryName,
            formattedStartDate: _formatDate(budget.startAt),
            formattedEndDate: _formatDate(budget.endAt),
          ),
          const SizedBox(height: 34),
          FilledButton.icon(
            onPressed: isChangingStatus ? null : () => _editBudget(context),
            style: AppStyles.primaryActionButton,
            icon: const Icon(Icons.edit_outlined, size: 17),
            label: const Text('Edit budget'),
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
            style: AppStyles.destructiveActionButton,
            icon: const Icon(Icons.delete_outline),
            label: const Text('Delete budget'),
          ),
        ],
      ),
    );
  }
}

class _BudgetSummaryCard extends StatelessWidget {
  const _BudgetSummaryCard({required this.budget});

  final Budget budget;

  @override
  Widget build(BuildContext context) {
    final statusColour = budget.active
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
                budget.categoryId == null
                    ? Icons.account_balance_wallet_outlined
                    : Icons.category_outlined,
                color: AppColours.ink,
                size: 19,
              ),
            ),
            const SizedBox(height: 7),
            Text(
              budget.name,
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
              amount: budget.limit.formatted,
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
                    budget.active ? Icons.check : Icons.pause_outlined,
                    color: statusColour,
                    size: 14,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    budget.active ? 'Active' : 'Paused',
                    style: TextStyle(
                      fontFamily: 'Farsan',
                      color: statusColour,
                      fontSize: 18,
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

class _BudgetInformationCard extends ConsumerWidget {
  const _BudgetInformationCard({
    required this.budget,
    required this.categoryName,
    required this.formattedStartDate,
    required this.formattedEndDate,
  });

  final Budget budget;
  final String categoryName;
  final String formattedStartDate;
  final String formattedEndDate;

  Color _statusColour(BudgetUsageStatus status) {
    return switch (status) {
      BudgetUsageStatus.belowThreshold => AppColours.healthyGreen,
      BudgetUsageStatus.thresholdReached => AppColours.signInYellow,
      BudgetUsageStatus.exceeded => AppColours.coral,
    };
  }

  IconData _statusIcon(BudgetUsageStatus status) {
    return switch (status) {
      BudgetUsageStatus.belowThreshold => Icons.check,
      BudgetUsageStatus.thresholdReached => Icons.warning_amber_rounded,
      BudgetUsageStatus.exceeded => Icons.warning_amber_rounded,
    };
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final usage = ref.watch(budgetUsageProvider(budget));

    return Container(
      decoration: AppStyles.outlinedSurface(
        color: AppColours.white,
        radius: 19,
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 15, 22, 14),
            child: usage.when(
              loading: () => const SizedBox(
                height: 105,
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (error, stackTrace) => const SizedBox(
                height: 105,
                child: Center(
                  child: Text(
                    'Unable to calculate budget usage.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'Farsan',
                      color: AppColours.ink,
                      fontSize: 18,
                    ),
                  ),
                ),
              ),
              data: (result) {
                final spent = Money(minorUnits: result.spentMinor).formatted;

                final remainingAmount = Money(
                  minorUnits: result.remainingMinor.abs(),
                ).formatted;

                final remainingLabel = result.remainingMinor >= 0
                    ? 'Remaining'
                    : 'Over budget by';

                final progress = (result.usagePercentage / 100).clamp(0.0, 1.0);

                final statusColour = _statusColour(result.status);

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Budget usage',
                      style: TextStyle(
                        fontFamily: 'Farsan',
                        color: AppColours.ink,
                        fontSize: 20,
                        height: 1,
                        letterSpacing: 1,
                      ),
                    ),
                    const SizedBox(height: 13),
                    Row(
                      children: [
                        Expanded(
                          child: _UsageValue(label: 'Spent', value: spent),
                        ),
                        Expanded(
                          child: _UsageValue(
                            label: remainingLabel,
                            value: remainingAmount,
                            alignment: CrossAxisAlignment.end,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 6,
                        color: statusColour,
                        backgroundColor: AppColours.progressTrack,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: _BudgetUsageStatusBadge(
                              label: result.status.label,
                              icon: _statusIcon(result.status),
                              colour: statusColour,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${result.usagePercentage.toStringAsFixed(1)}%',
                          style: const TextStyle(
                            fontFamily: 'Farsan',
                            color: AppColours.ink,
                            fontSize: 20,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
                    ),
                  ],
                );
              },
            ),
          ),
          const Divider(
            height: 1,
            thickness: 1,
            color: AppColours.progressTrack,
          ),
          AppDetailRow(
            icon: Icons.category_outlined,
            label: 'Budget category',
            value: categoryName,
          ),
          const Divider(
            height: 1,
            thickness: 1,
            color: AppColours.progressTrack,
          ),
          AppDetailRow(
            icon: Icons.calendar_view_month_outlined,
            label: 'Budget period',
            value: budget.periodType.label,
          ),
          const Divider(
            height: 1,
            thickness: 1,
            color: AppColours.progressTrack,
          ),
          AppDetailRow(
            icon: Icons.date_range_outlined,
            label: 'Start date',
            value: formattedStartDate,
          ),
          const Divider(
            height: 1,
            thickness: 1,
            color: AppColours.progressTrack,
          ),
          AppDetailRow(
            icon: Icons.event_available_outlined,
            label: 'End date',
            value: formattedEndDate,
          ),
          const Divider(
            height: 1,
            thickness: 1,
            color: AppColours.progressTrack,
          ),
          AppDetailRow(
            icon: Icons.notifications_outlined,
            label: 'Alert threshold',
            value: '${budget.alertThresholdPercentage}%',
          ),
        ],
      ),
    );
  }
}

class _UsageValue extends StatelessWidget {
  const _UsageValue({
    required this.label,
    required this.value,
    this.alignment = CrossAxisAlignment.start,
  });

  final String label;
  final String value;
  final CrossAxisAlignment alignment;

  @override
  Widget build(BuildContext context) {
    final amountAlignment = alignment == CrossAxisAlignment.end
        ? Alignment.centerRight
        : Alignment.centerLeft;

    return Column(
      crossAxisAlignment: alignment,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontFamily: 'Farsan',
            color: AppColours.ink,
            fontSize: 20,
            height: 1,
            letterSpacing: 0.4,
          ),
        ),
        const SizedBox(height: 3),
        ResponsiveAmountText(
          amount: value,
          maximumWidth: 130,
          alignment: amountAlignment,
          style: const TextStyle(
            fontFamily: 'Farsan',
            color: AppColours.ink,
            fontSize: 20,
            height: 1,
            letterSpacing: 0.4,
          ),
        ),
      ],
    );
  }
}

class _BudgetUsageStatusBadge extends StatelessWidget {
  const _BudgetUsageStatusBadge({
    required this.label,
    required this.icon,
    required this.colour,
  });

  final String label;
  final IconData icon;
  final Color colour;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: colour,
        border: Border.all(color: AppColours.ink, width: 1),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: AppColours.ink, size: 14),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              softWrap: true,
              style: const TextStyle(
                fontFamily: 'Farsan',
                color: AppColours.ink,
                fontSize: 15,
                height: 1,
                letterSpacing: 0.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
