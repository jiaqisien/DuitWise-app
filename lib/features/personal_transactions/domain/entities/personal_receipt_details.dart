class PersonalReceiptItem {
  const PersonalReceiptItem({
    required this.name,
    required this.quantity,
    required this.unitAmountMinor,
    required this.subtotalMinor,
    required this.categoryId,
  });

  final String name;
  final int quantity;
  final int unitAmountMinor;
  final int subtotalMinor;
  final String categoryId;
}

class PersonalReceiptDetails {
  const PersonalReceiptDetails({
    required this.merchantName,
    required this.subtotalMinor,
    this.discountMinor = 0,
    required this.taxMinor,
    required this.serviceChargeMinor,
    required this.items,
  });

  final String merchantName;
  final int subtotalMinor;
  final int discountMinor;
  final int taxMinor;
  final int serviceChargeMinor;
  final List<PersonalReceiptItem> items;
}
