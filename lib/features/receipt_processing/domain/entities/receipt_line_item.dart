class ReceiptLineItem {
  const ReceiptLineItem({
    required this.name,
    required this.quantity,
    required this.unitAmountMinor,
    required this.subtotalMinor,
    required this.categoryId,
    required this.aiSuggested,
  }) : assert(name != ''),
       assert(quantity > 0),
       assert(unitAmountMinor >= 0),
       assert(subtotalMinor >= 0),
       assert(categoryId != '');

  final String name;
  final int quantity;
  final int unitAmountMinor;
  final int subtotalMinor;
  final String categoryId;
  final bool aiSuggested;
}
