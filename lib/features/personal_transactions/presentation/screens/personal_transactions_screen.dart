import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router.dart';
import '../../application/personal_transaction_providers.dart';
import '../../domain/entities/personal_transaction.dart';
import '../../domain/entities/personal_transaction_enums.dart';
import '../../domain/entities/transaction_category.dart';
import '../icons/transaction_category_icons.dart';

class PersonalTransactionsScreen extends ConsumerWidget {
  const PersonalTransactionsScreen({super.key});

  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');

    return '$day/$month/${date.year}';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final transactions = ref.watch(personalTransactionsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Personal transactions')),
      body: transactions.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => _ErrorView(
          onRetry: () {
            ref.invalidate(personalTransactionsProvider);
          },
        ),
        data: (items) {
          if (items.isEmpty) {
            return const _EmptyTransactionView();
          }

          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(personalTransactionsProvider);
              await ref.read(personalTransactionsProvider.future);
            },
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: items.length,
              separatorBuilder: (context, index) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final transaction = items[index];

                return _TransactionCard(
                  transaction: transaction,
                  formattedDate: _formatDate(transaction.occurredAt),
                );
              },
            ),
          );
        },
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.all(16),
        child: Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () {
                  context.push(
                    AppRoutes.addPersonalTransaction,
                    extra: PersonalTransactionType.income,
                  );
                },
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.green,
                  side: const BorderSide(color: Colors.green),
                ),
                icon: const Icon(Icons.add),
                label: const Text('Add Income'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton.icon(
                onPressed: () {
                  context.push(
                    AppRoutes.addPersonalTransaction,
                    extra: PersonalTransactionType.expense,
                  );
                },
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.red,
                  foregroundColor: Colors.white,
                ),
                icon: const Icon(Icons.add),
                label: const Text('Add Expense'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TransactionCard extends StatelessWidget {
  const _TransactionCard({
    required this.transaction,
    required this.formattedDate,
  });

  final PersonalTransaction transaction;
  final String formattedDate;

  @override
  Widget build(BuildContext context) {
    final isIncome = transaction.type == PersonalTransactionType.income;
    final colour = isIncome ? Colors.green : Colors.red;
    final sign = isIncome ? '+' : '-';

    return Card(
      child: ListTile(
        onTap: () {
          context.push(
            AppRoutes.personalTransactionDetails,
            extra: transaction,
          );
        },
        leading: CircleAvatar(
          backgroundColor: colour.withValues(alpha: 0.12),
          foregroundColor: colour,
          child: Icon(
            TransactionCategoryIcons.forCategory(transaction.categoryId),
          ),
        ),
        title: Text(
          PredefinedTransactionCategories.nameFor(transaction.categoryId),
        ),
        subtitle: Text(
          transaction.note == null
              ? formattedDate
              : '$formattedDate • ${transaction.note}',
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 130),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerRight,
            child: Text(
              '$sign${transaction.amount.formatted}',
              maxLines: 1,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: colour,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _EmptyTransactionView extends StatelessWidget {
  const _EmptyTransactionView();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.receipt_long_outlined,
              size: 64,
              color: Theme.of(context).colorScheme.outline,
            ),
            const SizedBox(height: 16),
            Text(
              'No transactions yet',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            const Text(
              'Add your first income or expense to begin tracking your finances.',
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
              'Unable to load your transactions.',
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
