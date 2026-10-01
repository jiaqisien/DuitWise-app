import 'receipt_line_item.dart';

class ReceiptDraft {
  const ReceiptDraft({
    required this.merchantName,
    required this.transactionDate,
    required this.lineItems,
    required this.subtotalMinor,
    required this.taxMinor,
    required this.serviceChargeMinor,
    required this.totalMinor,
    required this.currency,
    required this.categoryId,
    required this.aiAssisted,
  }) : assert(merchantName != ''),
       assert(subtotalMinor >= 0),
       assert(taxMinor >= 0),
       assert(serviceChargeMinor >= 0),
       assert(totalMinor > 0),
       assert(currency != ''),
       assert(categoryId != '');

  final String merchantName;
  final DateTime transactionDate;
  final List<ReceiptLineItem> lineItems;

  final int subtotalMinor;
  final int taxMinor;
  final int serviceChargeMinor;
  final int totalMinor;

  final String currency;
  final String categoryId;
  final bool aiAssisted;
}
