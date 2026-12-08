import 'receipt_line_item.dart';

class ReceiptDraft {
  const ReceiptDraft({
    required this.merchantName,
    required this.transactionDate,
    required this.lineItems,
    required this.subtotalMinor,
    this.discountMinor = 0,
    required this.taxMinor,
    required this.serviceChargeMinor,
    required this.totalMinor,
    required this.currency,
    required this.categoryId,
    required this.aiAssisted,
  });

  final String merchantName;
  final DateTime? transactionDate;
  final List<ReceiptLineItem> lineItems;

  final int subtotalMinor;
  final int discountMinor;
  final int taxMinor;
  final int serviceChargeMinor;
  final int totalMinor;

  final String currency;
  final String categoryId;
  final bool aiAssisted;
}
