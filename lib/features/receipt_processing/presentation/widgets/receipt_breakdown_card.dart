import 'package:flutter/material.dart';

import '../../../../app/app_colours.dart';
import '../../../../core/presentation/widgets/responsive_amount_text.dart';

class ReceiptBreakdownItem {
  const ReceiptBreakdownItem({
    required this.name,
    required this.quantity,
    required this.unitAmountMinor,
    required this.subtotalMinor,
    required this.categoryName,
  });

  final String name;
  final int quantity;
  final int unitAmountMinor;
  final int subtotalMinor;
  final String categoryName;
}

class ReceiptBreakdownCard extends StatelessWidget {
  const ReceiptBreakdownCard({
    required this.merchantName,
    required this.items,
    required this.subtotalMinor,
    this.discountMinor = 0,
    required this.taxMinor,
    required this.serviceChargeMinor,
    this.title = 'Receipt breakdown',
    this.onEdit,
    super.key,
  });

  final String title;
  final String merchantName;
  final List<ReceiptBreakdownItem> items;
  final int subtotalMinor;
  final int discountMinor;
  final int taxMinor;
  final int serviceChargeMinor;
  final VoidCallback? onEdit;

  String _formatMoney(int amountMinor) {
    return 'RM ${(amountMinor / 100).toStringAsFixed(2)}';
  }

  @override
  Widget build(BuildContext context) {
    final totalMinor =
        subtotalMinor - discountMinor + taxMinor + serviceChargeMinor;
    final merchant = merchantName.trim().isEmpty
        ? 'Unknown merchant'
        : merchantName.trim();
    final itemLabel = items.length == 1 ? '1 item' : '${items.length} items';

    return Card(
      margin: EdgeInsets.zero,
      color: AppColours.white,
      elevation: 4,
      shadowColor: const Color(0x40000000),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        side: const BorderSide(color: AppColours.ink, width: 1),
        borderRadius: BorderRadius.circular(19),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(
          dividerColor: Colors.transparent,
          splashColor: AppColours.signInYellow.withValues(alpha: 0.12),
          highlightColor: AppColours.signInYellow.withValues(alpha: 0.08),
        ),
        child: ExpansionTile(
          shape: const RoundedRectangleBorder(side: BorderSide.none),
          collapsedShape: const RoundedRectangleBorder(side: BorderSide.none),
          iconColor: AppColours.ink,
          collapsedIconColor: AppColours.ink,
          tilePadding: const EdgeInsets.fromLTRB(16, 4, 12, 4),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          leading: const Icon(
            Icons.receipt_long_outlined,
            color: AppColours.ink,
            size: 22,
          ),
          title: Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  softWrap: true,
                  style: const TextStyle(
                    fontFamily: 'Farsan',
                    color: AppColours.ink,
                    fontSize: 18,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
              if (onEdit != null)
                IconButton(
                  onPressed: onEdit,
                  tooltip: 'Edit receipt',
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(
                    Icons.edit_outlined,
                    color: AppColours.ink,
                    size: 18,
                  ),
                ),
            ],
          ),
          subtitle: Text(
            '$merchant • $itemLabel',
            softWrap: true,
            style: const TextStyle(
              fontFamily: 'Farsan',
              color: AppColours.mutedText,
              fontSize: 15,
              letterSpacing: 0.5,
            ),
          ),
          children: [
            ...items.map(
              (item) => _ReceiptBreakdownItemTile(
                item: item,
                formattedUnitAmount: _formatMoney(item.unitAmountMinor),
                formattedSubtotal: _formatMoney(item.subtotalMinor),
              ),
            ),
            const Divider(color: AppColours.progressTrack, height: 20),
            _ReceiptAmountRow(
              label: 'Subtotal',
              value: _formatMoney(subtotalMinor),
            ),
            if (discountMinor > 0)
              _ReceiptAmountRow(
                label: 'Discount',
                value: '-${_formatMoney(discountMinor)}',
              ),
            _ReceiptAmountRow(label: 'Tax', value: _formatMoney(taxMinor)),
            _ReceiptAmountRow(
              label: 'Service charge',
              value: _formatMoney(serviceChargeMinor),
            ),
            const Divider(color: AppColours.progressTrack, height: 20),
            _ReceiptAmountRow(
              label: 'Total',
              value: _formatMoney(totalMinor),
              emphasised: true,
            ),
          ],
        ),
      ),
    );
  }
}

class _ReceiptBreakdownItemTile extends StatelessWidget {
  const _ReceiptBreakdownItemTile({
    required this.item,
    required this.formattedUnitAmount,
    required this.formattedSubtotal,
  });

  final ReceiptBreakdownItem item;
  final String formattedUnitAmount;
  final String formattedSubtotal;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: const BoxDecoration(
              color: AppColours.paleYellow,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.receipt_outlined,
              color: AppColours.ink,
              size: 16,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.name,
                  softWrap: true,
                  style: const TextStyle(
                    fontFamily: 'Farsan',
                    color: AppColours.ink,
                    fontSize: 16,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${item.quantity} × $formattedUnitAmount',
                  style: const TextStyle(
                    fontFamily: 'Farsan',
                    color: AppColours.ink,
                    fontSize: 15,
                    letterSpacing: 0.5,
                  ),
                ),
                Text(
                  item.categoryName,
                  softWrap: true,
                  style: const TextStyle(
                    fontFamily: 'Farsan',
                    color: AppColours.mutedText,
                    fontSize: 14,
                    letterSpacing: 0.5,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          ResponsiveAmountText(
            amount: formattedSubtotal,
            maximumWidth: 105,
            style: const TextStyle(
              fontFamily: 'Farsan',
              color: AppColours.ink,
              fontSize: 15,
              letterSpacing: 0.5,
            ),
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
    final style = TextStyle(
      fontFamily: 'Farsan',
      color: AppColours.ink,
      fontSize: emphasised ? 18 : 15,
      fontWeight: emphasised ? FontWeight.w600 : FontWeight.w400,
      letterSpacing: 0.5,
    );

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Expanded(child: Text(label, style: style)),
          ResponsiveAmountText(amount: value, maximumWidth: 140, style: style),
        ],
      ),
    );
  }
}
