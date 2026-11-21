import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/entities/group_expense.dart';
import '../../domain/entities/group_expense_allocation.dart';
import '../../domain/entities/group_expense_item.dart';
import '../mappers/group_expense_allocation_mapper.dart';
import '../mappers/group_expense_item_mapper.dart';
import '../mappers/group_expense_mapper.dart';

class FirestoreGroupExpenseDataSource {
  FirestoreGroupExpenseDataSource(this._firestore);

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> _expenses(String groupId) {
    return _firestore.collection('groups').doc(groupId).collection('expenses');
  }

  Stream<List<GroupExpense>> watchGroupExpenses({required String groupId}) {
    return _expenses(groupId)
        .orderBy('occurredAt', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map(GroupExpenseMapper.fromFirestore)
              .toList(growable: false),
        );
  }

  Future<GroupExpense?> getGroupExpense({
    required String groupId,
    required String expenseId,
  }) async {
    final document = await _expenses(groupId).doc(expenseId).get();

    if (!document.exists) {
      return null;
    }

    return GroupExpenseMapper.fromFirestore(document);
  }

  Future<List<GroupExpenseItem>> getGroupExpenseItems({
    required String groupId,
    required String expenseId,
  }) async {
    final snapshot = await _expenses(
      groupId,
    ).doc(expenseId).collection('items').orderBy('createdAt').get();

    return snapshot.docs
        .map(GroupExpenseItemMapper.fromFirestore)
        .toList(growable: false);
  }

  Future<List<GroupExpenseAllocation>> getGroupExpenseAllocations({
    required String groupId,
    required String expenseId,
  }) async {
    final snapshot = await _expenses(
      groupId,
    ).doc(expenseId).collection('allocations').orderBy('userId').get();

    return snapshot.docs
        .map(GroupExpenseAllocationMapper.fromFirestore)
        .toList(growable: false);
  }

  Future<String> createGroupExpense({
    required GroupExpense expense,
    required List<GroupExpenseAllocation> allocations,
    required List<GroupExpenseItem> items,
  }) async {
    if (expense.id.isEmpty) {
      throw ArgumentError('The group expense ID is required.');
    }

    if (expense.groupId.isEmpty) {
      throw ArgumentError('The group ID is required.');
    }

    if (allocations.isEmpty) {
      throw ArgumentError('At least one allocation is required.');
    }

    if (items.length > 100) {
      throw ArgumentError('An expense cannot contain more than 100 items.');
    }

    final expenseDocument = _expenses(expense.groupId).doc(expense.id);

    final batch = _firestore.batch();

    batch.set(expenseDocument, {
      ...GroupExpenseMapper.toFirestore(expense),
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    for (final allocation in allocations) {
      final allocationDocument = expenseDocument
          .collection('allocations')
          .doc(allocation.userId);

      batch.set(allocationDocument, {
        ...GroupExpenseAllocationMapper.toFirestore(allocation),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }

    for (final item in items) {
      final itemDocument = expenseDocument.collection('items').doc(item.id);

      batch.set(itemDocument, {
        ...GroupExpenseItemMapper.toFirestore(item),
        'createdAt': FieldValue.serverTimestamp(),
      });
    }

    await batch.commit();

    return expenseDocument.id;
  }
}
