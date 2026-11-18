import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/entities/group_expense_item.dart';

abstract final class GroupExpenseItemMapper {
  static Map<String, Object?> toFirestore(GroupExpenseItem item) {
    return {
      'itemId': item.id,
      'expenseId': item.expenseId,
      'name': item.name,
      'quantity': item.quantity,
      'unitAmountMinor': item.unitAmountMinor,
      'subtotalMinor': item.subtotalMinor,
      'categoryId': item.categoryId,
      'aiSuggested': item.aiSuggested,
    };
  }

  static GroupExpenseItem fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final data = document.data();

    if (data == null) {
      throw StateError(
        'Group expense item ${document.id} does not contain data.',
      );
    }

    return GroupExpenseItem(
      id: data['itemId'] as String? ?? document.id,
      expenseId: data['expenseId'] as String,
      name: data['name'] as String,
      quantity: data['quantity'] as int,
      unitAmountMinor: data['unitAmountMinor'] as int,
      subtotalMinor: data['subtotalMinor'] as int,
      categoryId: data['categoryId'] as String,
      aiSuggested: data['aiSuggested'] as bool,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
    );
  }
}
