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
import '../../domain/entities/personal_receipt_details.dart';
import '../../../../core/presentation/widgets/responsive_amount_text.dart';
import '../../../../core/presentation/widgets/app_detail_row.dart';
import '../../../../app/app_colours.dart';
import '../../../../app/app_styles.dart';
import '../../../../core/presentation/widgets/app_page_scaffold.dart';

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
    final receiptDetails = transaction.receiptDetails;

    final categoryName = PredefinedTransactionCategories.nameFor(
      transaction.categoryId,
    );

    return AppPageScaffold(
      title: 'Transaction details',
      onBack: () => context.pop(),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(33, 30, 20, 40),
        children: [
          _TransactionSummaryCard(
            transaction: transaction,
            categoryName: categoryName,
            isIncome: isIncome,
          ),
          const SizedBox(height: 14),
          _TransactionInformationCard(
            transaction: transaction,
            formattedDate: _formatDate(transaction.occurredAt),
          ),
          if (receiptDetails != null) ...[
            const SizedBox(height: 14),
            _ReceiptBreakdownCard(details: receiptDetails),
          ],
          const SizedBox(height: 34),
          FilledButton.icon(
            onPressed: isDeleting ? null : () => _editTransaction(context),
            style: AppStyles.primaryActionButton,
            icon: const Icon(Icons.edit_outlined, size: 17),
            label: const Text('Edit transaction'),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: isDeleting
                ? null
                : () => _deleteTransaction(context, ref),
            style: AppStyles.destructiveActionButton,
            icon: isDeleting
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.delete_outline, size: 17),
            label: Text(isDeleting ? 'Deleting...' : 'Delete transaction'),
          ),
        ],
      ),
    );
  }
}

class _TransactionSummaryCard extends StatelessWidget {
  const _TransactionSummaryCard({
    required this.transaction,
    required this.categoryName,
    required this.isIncome,
  });

  final PersonalTransaction transaction;
  final String categoryName;
  final bool isIncome;

  @override
  Widget build(BuildContext context) {
    final accentColour = isIncome
        ? AppColours.activeGreen
        : AppColours.deleteRed;

    final markerColour = isIncome
        ? AppColours.healthyGreen
        : AppColours.deleteRed;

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
              decoration: BoxDecoration(
                color: markerColour.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(
                TransactionCategoryIcons.forCategory(transaction.categoryId),
                color: accentColour,
                size: 19,
              ),
            ),
            const SizedBox(height: 7),
            Text(
              categoryName,
              softWrap: true,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: 'Farsan',
                color: AppColours.ink,
                fontSize: 20,
                height: 1,
                letterSpacing: 0.6,
              ),
            ),
            const SizedBox(height: 5),
            ResponsiveAmountText(
              amount: transaction.amount.formatted,
              maximumWidth: 280,
              alignment: Alignment.center,
              style: TextStyle(
                fontFamily: 'Farsan',
                color: accentColour,
                fontSize: 25,
                fontWeight: FontWeight.w600,
                height: 1,
                letterSpacing: 0.7,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              transaction.type.label,
              softWrap: true,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: 'Farsan',
                color: AppColours.ink,
                fontSize: 18,
                height: 1,
                letterSpacing: 0.4,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TransactionInformationCard extends StatelessWidget {
  const _TransactionInformationCard({
    required this.transaction,
    required this.formattedDate,
  });

  final PersonalTransaction transaction;
  final String formattedDate;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: AppStyles.outlinedSurface(
        color: AppColours.white,
        radius: 19,
      ),
      child: Column(
        children: [
          AppDetailRow(
            icon: Icons.calendar_today_outlined,
            label: 'Date',
            value: formattedDate,
          ),
          const Divider(
            height: 1,
            thickness: 1,
            color: AppColours.progressTrack,
          ),
          AppDetailRow(
            icon: Icons.payment_outlined,
            label: 'Payment method',
            value: transaction.paymentMethod.label,
          ),
          const Divider(
            height: 1,
            thickness: 1,
            color: AppColours.progressTrack,
          ),
          AppDetailRow(
            icon: Icons.input_outlined,
            label: 'Source',
            value: transaction.source.label,
          ),
          const Divider(
            height: 1,
            thickness: 1,
            color: AppColours.progressTrack,
          ),
          AppDetailRow(
            icon: Icons.notes_outlined,
            label: 'Notes',
            value: transaction.note ?? 'No notes',
          ),
        ],
      ),
    );
  }
}

class _ReceiptBreakdownCard extends StatelessWidget {
  const _ReceiptBreakdownCard({required this.details});

  final PersonalReceiptDetails details;

  String _formatMoney(int amountMinor) {
    return 'RM ${(amountMinor / 100).toStringAsFixed(2)}';
  }

  @override
  Widget build(BuildContext context) {
    final totalMinor =
        details.subtotalMinor + details.taxMinor + details.serviceChargeMinor;

    return Card(
      child: ExpansionTile(
        leading: const Icon(Icons.receipt_long_outlined),
        title: const Text('Receipt breakdown'),
        subtitle: Text(details.merchantName),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        children: [
          ...details.items.map(
            (item) => ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(item.name),
              subtitle: Text(
                '${item.quantity} x '
                '${_formatMoney(item.unitAmountMinor)}\n'
                '${PredefinedTransactionCategories.nameFor(item.categoryId)}',
              ),
              isThreeLine: true,
              trailing: ResponsiveAmountText(
                amount: _formatMoney(item.subtotalMinor),
                maximumWidth: 110,
              ),
            ),
          ),
          const Divider(),
          _ReceiptAmountRow(
            label: 'Subtotal',
            value: _formatMoney(details.subtotalMinor),
          ),
          _ReceiptAmountRow(
            label: 'Tax',
            value: _formatMoney(details.taxMinor),
          ),
          _ReceiptAmountRow(
            label: 'Service charge',
            value: _formatMoney(details.serviceChargeMinor),
          ),
          const Divider(),
          _ReceiptAmountRow(
            label: 'Total',
            value: _formatMoney(totalMinor),
            emphasised: true,
          ),
        ],
      ),
    );
  }
}

class _ReceiptAmountRow extends StatelessWidget {
  const _ReceiptAmountRow({
    required this.label,
    required this.value,
    this.emphasised = false,
  });

  final String label;
  final String value;
  final bool emphasised;

  @override
  Widget build(BuildContext context) {
    final style = emphasised
        ? Theme.of(context).textTheme.titleMedium
        : Theme.of(context).textTheme.bodyMedium;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(child: Text(label, style: style)),
          ResponsiveAmountText(amount: value, maximumWidth: 140, style: style),
        ],
      ),
    );
  }
}
