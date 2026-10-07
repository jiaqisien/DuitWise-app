class ReceiptLineItem {
  const ReceiptLineItem({
    required this.name,
    required this.quantity,
    required this.unitAmountMinor,
    required this.subtotalMinor,
    required this.categoryId,
    required this.aiSuggested,
  });

  final String name;
  final int quantity;
  final int unitAmountMinor;
  final int subtotalMinor;
  final String categoryId;
  final bool aiSuggested;
}
