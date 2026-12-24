// This screen lists recurring expense schedules and their current status.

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
import '../../../../app/app_colours.dart';
import '../../../../app/app_styles.dart';
import '../../../../core/presentation/widgets/app_page_scaffold.dart';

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

    return AppPageScaffold(
      title: 'Recurring expenses',
      onBack: () => context.pop(),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          context.push(AppRoutes.addRecurringExpense);
        },
        foregroundColor: AppColours.ink,
        backgroundColor: AppColours.signInYellow,
        elevation: 4,
        shape: const StadiumBorder(
          side: BorderSide(color: AppColours.ink, width: 1),
        ),
        label: const Text(
          '+ Add schedule',
          style: TextStyle(
            fontFamily: 'Farsan',
            fontSize: 20,
            letterSpacing: 0.7,
          ),
        ),
      ),
      child: recurringExpenses.when(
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
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 100),
              itemCount: items.length,
              separatorBuilder: (context, index) {
                return const SizedBox(height: 24);
              },
              itemBuilder: (context, index) {
                final recurringExpense = items[index];

                return _RecurringExpenseCard(
                  recurringExpense: recurringExpense,
                  formattedDueDate: _formatDate(recurringExpense.nextDueAt),
                );
              },
            ),
          );
        },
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

    final statusColour = recurringExpense.active
        ? AppColours.activeGreen
        : AppColours.ink;

    return Container(
      constraints: const BoxConstraints(minHeight: 96),
      decoration: AppStyles.outlinedSurface(
        color: AppColours.white,
        radius: 19,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(19),
          onTap: () {
            context.push(
              AppRoutes.recurringExpenseDetails,
              extra: recurringExpense,
            );
          },
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
            child: Row(
              children: [
                Align(
                  alignment: Alignment.topCenter,
                  child: Container(
                    width: 28,
                    height: 28,
                    decoration: const BoxDecoration(
                      color: AppColours.paleYellow,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      TransactionCategoryIcons.forCategory(
                        recurringExpense.categoryId,
                      ),
                      color: AppColours.ink,
                      size: 20,
                    ),
                  ),
                ),
                const SizedBox(width: 15),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        recurringExpense.title,
                        softWrap: true,
                        style: const TextStyle(
                          fontFamily: 'Farsan',
                          color: AppColours.ink,
                          fontSize: 20,
                          height: 1,
                          letterSpacing: 0.6,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: AppColours.signInYellow,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          categoryName,
                          softWrap: true,
                          style: const TextStyle(
                            fontFamily: 'Farsan',
                            color: AppColours.ink,
                            fontSize: 15,
                            height: 1,
                            letterSpacing: 0.3,
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          const Icon(
                            Icons.calendar_view_month_outlined,
                            color: AppColours.ink,
                            size: 15,
                          ),
                          const SizedBox(width: 5),
                          Expanded(
                            child: Text(
                              recurringExpense.frequency.description(
                                recurringExpense.interval,
                              ),
                              softWrap: true,
                              style: const TextStyle(
                                fontFamily: 'Farsan',
                                color: AppColours.ink,
                                fontSize: 17,
                                height: 1,
                                letterSpacing: 0.3,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          const Icon(
                            Icons.access_time_outlined,
                            color: AppColours.ink,
                            size: 15,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            'Due $formattedDueDate',
                            style: const TextStyle(
                              fontFamily: 'Farsan',
                              color: AppColours.ink,
                              fontSize: 17,
                              height: 1,
                              letterSpacing: 0.3,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  width: 82,
                  height: 80,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: AppColours.white,
                          border: Border.all(color: statusColour, width: 1),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          recurringExpense.active ? 'Active' : 'Paused',
                          style: TextStyle(
                            fontFamily: 'Farsan',
                            color: statusColour,
                            fontSize: 15,
                            height: 1,
                            letterSpacing: 0.3,
                          ),
                        ),
                      ),
                      ResponsiveAmountText(
                        amount: recurringExpense.amount.formatted,
                        maximumWidth: 82,
                        alignment: Alignment.centerRight,
                        style: const TextStyle(
                          fontFamily: 'Farsan',
                          color: AppColours.ink,
                          fontSize: 20,
                          height: 1,
                          letterSpacing: 0.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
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
      child: Transform.translate(
        offset: const Offset(0, -35),
        child: const Padding(
          padding: EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.event_repeat_outlined,
                size: 52,
                color: AppColours.mutedText,
              ),
              SizedBox(height: 12),
              Text(
                'No recurring expenses yet',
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
