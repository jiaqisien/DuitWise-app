class GroupExpenseItem {
  const GroupExpenseItem({
    required this.id,
    required this.expenseId,
    required this.name,
    required this.quantity,
    required this.unitAmountMinor,
    required this.subtotalMinor,
    required this.categoryId,
    required this.aiSuggested,
    this.participantIds = const [],
    this.createdAt,
  }) : assert(id != ''),
       assert(expenseId != ''),
       assert(name != ''),
       assert(quantity > 0),
       assert(unitAmountMinor >= 0),
       assert(subtotalMinor == unitAmountMinor * quantity),
       assert(categoryId != '');

  final String id;
  final String expenseId;
  final String name;
  final int quantity;
  final int unitAmountMinor;
  final int subtotalMinor;
  final String categoryId;
  final bool aiSuggested;
  final List<String> participantIds;
  final DateTime? createdAt;
}
