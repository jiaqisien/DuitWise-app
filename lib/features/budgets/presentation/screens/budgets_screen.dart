// This screen lists budgets and shows their current spending status.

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
import '../../../../app/app_colours.dart';
import '../../../../core/presentation/widgets/app_brand_header.dart';
import '../../../../core/presentation/widgets/app_section_header.dart';
import '../../../../app/app_styles.dart';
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
      backgroundColor: AppColours.background,
      body: ColoredBox(
        color: AppColours.paleYellow,
        child: SafeArea(
          bottom: false,
          child: ColoredBox(
            color: AppColours.background,
            child: Column(
              children: [
                const AppBrandHeader(),
                AppSectionHeader(title: 'Budgets', onBack: () => context.pop()),
                Expanded(
                  child: budgets.when(
                    loading: () =>
                        const Center(child: CircularProgressIndicator()),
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
                          padding: const EdgeInsets.fromLTRB(24, 20, 24, 100),
                          itemCount: items.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 24),
                          itemBuilder: (context, index) {
                            final budget = items[index];

                            return _BudgetCard(
                              budget: budget,
                              formattedStartDate: _formatDate(budget.startAt),
                              formattedEndDate: _formatDate(budget.endAt),
                            );
                          },
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          context.push(AppRoutes.addBudget);
        },
        elevation: 4,
        foregroundColor: AppColours.ink,
        backgroundColor: AppColours.signInYellow,
        shape: const StadiumBorder(
          side: BorderSide(color: AppColours.ink, width: 1),
        ),
        icon: const Icon(Icons.add, size: 18),
        label: const Text(
          'Add budget',
          style: TextStyle(
            fontFamily: 'Farsan',
            fontSize: 20,
            letterSpacing: 1,
          ),
        ),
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

    final categoryName = budget.categoryId == null
        ? 'All expenses'
        : PredefinedTransactionCategories.nameFor(budget.categoryId!);

    return Container(
      constraints: const BoxConstraints(minHeight: 169),
      decoration: AppStyles.outlinedSurface(
        color: AppColours.white,
        radius: 19,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(19),
        child: InkWell(
          onTap: () {
            context.push(AppRoutes.budgetDetails, extra: budget);
          },
          borderRadius: BorderRadius.circular(19),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(13, 11, 13, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 3),
                      child: Container(
                        width: 29,
                        height: 29,
                        decoration: const BoxDecoration(
                          color: AppColours.paleYellow,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          budget.categoryId == null
                              ? Icons.account_balance_wallet_outlined
                              : Icons.category_outlined,
                          color: AppColours.ink,
                          size: 23,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(width: 10),
                          Text(
                            budget.name,
                            softWrap: true,
                            style: const TextStyle(
                              fontFamily: 'Farsan',
                              color: AppColours.ink,
                              fontSize: 20,
                              height: 1,
                              letterSpacing: 1,
                            ),
                          ),
                          const SizedBox(height: 7),
                          Text(
                            categoryName,
                            softWrap: true,
                            style: const TextStyle(
                              fontFamily: 'Farsan',
                              color: AppColours.ink,
                              fontSize: 17,
                              height: 1,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    _BudgetActivityBadge(active: budget.active),
                  ],
                ),
                const SizedBox(height: 11),
                Text(
                  '${budget.periodType.label}: '
                  '$formattedStartDate – $formattedEndDate',
                  style: const TextStyle(
                    fontFamily: 'Farsan',
                    color: AppColours.ink,
                    fontSize: 17,
                    height: 1,
                    letterSpacing: 0.4,
                  ),
                ),
                const SizedBox(height: 10),
                usage.when(
                  loading: () => const LinearProgressIndicator(
                    minHeight: 6,
                    color: AppColours.signInYellow,
                    backgroundColor: AppColours.progressTrack,
                  ),
                  error: (error, stackTrace) => const Text(
                    'Unable to calculate budget usage.',
                    style: TextStyle(
                      fontFamily: 'Farsan',
                      color: AppColours.ink,
                      fontSize: 17,
                    ),
                  ),
                  data: (result) {
                    final spent = Money(
                      minorUnits: result.spentMinor,
                    ).formatted;

                    final progress = (result.usagePercentage / 100).clamp(
                      0.0,
                      1.0,
                    );

                    final statusColour = _statusColour(result.status);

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
                                  color: AppColours.ink,
                                  fontSize: 20,
                                  letterSpacing: 0.4,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: ResponsiveAmountText(
                                amount: 'of ${budget.limit.formatted}',
                                maximumWidth: 140,
                                alignment: Alignment.centerRight,
                                style: const TextStyle(
                                  color: AppColours.ink,
                                  fontSize: 20,
                                  letterSpacing: 0.4,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(999),
                          child: LinearProgressIndicator(
                            value: progress,
                            minHeight: 7,
                            color: statusColour,
                            backgroundColor: AppColours.progressTrack,
                          ),
                        ),
                        const SizedBox(height: 11),
                        Row(
                          children: [
                            Expanded(
                              child: Align(
                                alignment: Alignment.centerLeft,
                                child: _BudgetUsageBadge(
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
                                fontSize: 17,
                                letterSpacing: 0.4,
                              ),
                            ),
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
      ),
    );
  }
}

class _BudgetActivityBadge extends StatelessWidget {
  const _BudgetActivityBadge({required this.active});

  final bool active;

  @override
  Widget build(BuildContext context) {
    final colour = active ? AppColours.activeGreen : AppColours.ink;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 2),
      decoration: BoxDecoration(
        color: AppColours.white,
        border: Border.all(color: colour, width: 1),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        active ? 'Active' : 'Paused',
        style: TextStyle(
          fontFamily: 'Farsan',
          color: colour,
          fontSize: 15,
          height: 1,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}

class _BudgetUsageBadge extends StatelessWidget {
  const _BudgetUsageBadge({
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

class _EmptyBudgetView extends StatelessWidget {
  const _EmptyBudgetView();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Transform.translate(
        offset: const Offset(0, -35),
        child: const Padding(
          padding: EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.account_balance_wallet_outlined,
                size: 52,
                color: AppColours.mutedText,
              ),
              SizedBox(height: 12),
              Text(
                'No budgets yet',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColours.ink,
                  fontSize: 20,
                  letterSpacing: 1,
                ),
              ),
            ],
          ),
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
