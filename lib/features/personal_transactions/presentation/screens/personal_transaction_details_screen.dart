import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router.dart';
import '../../application/personal_transaction_controller.dart';
import '../../domain/entities/personal_transaction.dart';
import '../../domain/entities/personal_transaction_enums.dart';
import '../../domain/entities/transaction_category.dart';
import '../extensions/personal_transaction_display_extensions.dart';
import '../icons/transaction_category_icons.dart';

class PersonalTransactionDetailsScreen extends ConsumerWidget {
  const PersonalTransactionDetailsScreen({
    required this.transaction,
    super.key,
  });

  final PersonalTransaction transaction;

  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');

    return '$day/$month/${date.year}';
  }

  Future<void> _editTransaction(BuildContext context) async {
    final updated = await context.push<bool>(
      AppRoutes.editPersonalTransaction,
      extra: transaction,
    );

    if (updated == true && context.mounted) {
      Navigator.of(context).pop();
    }
  }

  Future<void> _deleteTransaction(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete transaction?'),
          content: const Text('This transaction will be permanently removed.'),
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
        .read(personalTransactionControllerProvider.notifier)
        .deleteTransaction(transactionId: transaction.id);

    if (!context.mounted) {
      return;
    }

    if (succeeded) {
      Navigator.of(context).pop();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Transaction deleted successfully.')),
      );
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Unable to delete the transaction. Please try again.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controllerState = ref.watch(personalTransactionControllerProvider);
    final isDeleting = controllerState.isLoading;
    final isIncome = transaction.type == PersonalTransactionType.income;
    final colour = isIncome ? Colors.green : Colors.red;

    return Scaffold(
      appBar: AppBar(title: const Text('Transaction details')),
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
                    backgroundColor: colour.withValues(alpha: 0.12),
                    foregroundColor: colour,
                    child: Icon(
                      TransactionCategoryIcons.forCategory(
                        transaction.categoryId,
                      ),
                      size: 30,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    PredefinedTransactionCategories.nameFor(
                      transaction.categoryId,
                    ),
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    transaction.amount.formatted,
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      color: colour,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(transaction.type.label),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Column(
              children: [
                _DetailTile(
                  icon: Icons.calendar_today_outlined,
                  label: 'Date',
                  value: _formatDate(transaction.occurredAt),
                ),
                const Divider(height: 1),
                _DetailTile(
                  icon: Icons.payment_outlined,
                  label: 'Payment method',
                  value: transaction.paymentMethod.label,
                ),
                const Divider(height: 1),
                _DetailTile(
                  icon: Icons.input_outlined,
                  label: 'Source',
                  value: transaction.source.label,
                ),
                const Divider(height: 1),
                _DetailTile(
                  icon: Icons.notes_outlined,
                  label: 'Notes',
                  value: transaction.note ?? 'No notes',
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: isDeleting ? null : () => _editTransaction(context),
            icon: const Icon(Icons.edit_outlined),
            label: const Text('Edit transaction'),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: isDeleting
                ? null
                : () => _deleteTransaction(context, ref),
            icon: isDeleting
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.delete_outline),
            label: Text(isDeleting ? 'Deleting...' : 'Delete transaction'),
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
