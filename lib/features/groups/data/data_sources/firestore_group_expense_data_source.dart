import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/entities/group_expense.dart';
import '../../domain/entities/group_enums.dart';
import '../../domain/entities/group_expense_allocation.dart';
import '../../domain/entities/group_expense_item.dart';
import '../../domain/entities/group_expense_settlement.dart';
import '../mappers/group_expense_allocation_mapper.dart';
import '../mappers/group_expense_item_mapper.dart';
import '../mappers/group_expense_mapper.dart';
import '../mappers/group_expense_settlement_mapper.dart';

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

  Future<void> updateGroupExpense({
    required GroupExpense expense,
    required List<GroupExpenseAllocation> allocations,
    required List<GroupExpenseItem> items,
  }) async {
    if (expense.id.isEmpty || expense.groupId.isEmpty) {
      throw ArgumentError('The group expense reference is required.');
    }

    if (expense.settlementStatus != GroupExpenseSettlementStatus.unsettled) {
      throw StateError('Only an unsettled group expense can be edited.');
    }

    if (allocations.isEmpty) {
      throw ArgumentError('At least one allocation is required.');
    }

    if (items.length > 100) {
      throw ArgumentError('An expense cannot contain more than 100 items.');
    }

    final expenseDocument = _expenses(expense.groupId).doc(expense.id);

    final expenseSnapshot = await expenseDocument.get();

    if (!expenseSnapshot.exists) {
      throw StateError('The group expense could not be found.');
    }

    final existingExpense = GroupExpenseMapper.fromFirestore(expenseSnapshot);

    if (existingExpense.payerId != expense.payerId) {
      throw StateError('The expense payer cannot be changed.');
    }

    if (existingExpense.createdBy != expense.createdBy) {
      throw StateError('The expense creator cannot be changed.');
    }

    if (existingExpense.settlementStatus !=
        GroupExpenseSettlementStatus.unsettled) {
      throw StateError('An expense with recorded payments cannot be edited.');
    }

    final settlementSnapshot = await expenseDocument
        .collection('settlements')
        .limit(1)
        .get();

    if (settlementSnapshot.docs.isNotEmpty) {
      throw StateError('An expense with recorded payments cannot be edited.');
    }

    final hasInvalidAllocation = allocations.any((allocation) {
      final isPayerAllocation = allocation.userId == expense.payerId;

      if (isPayerAllocation) {
        return allocation.settledMinor != allocation.shareMinor ||
            allocation.outstandingMinor != 0 ||
            allocation.status != GroupAllocationStatus.settled;
      }

      if (allocation.shareMinor == 0) {
        return allocation.settledMinor != 0 ||
            allocation.outstandingMinor != 0 ||
            allocation.status != GroupAllocationStatus.settled;
      }

      return allocation.settledMinor != 0 ||
          allocation.outstandingMinor != allocation.shareMinor ||
          allocation.status != GroupAllocationStatus.unpaid;
    });

    if (hasInvalidAllocation) {
      throw StateError('Updated allocations cannot contain recorded payments.');
    }

    final existingAllocationSnapshot = await expenseDocument
        .collection('allocations')
        .get();

    final existingItemSnapshot = await expenseDocument
        .collection('items')
        .get();

    final updatedAllocationIds = allocations
        .map((allocation) => allocation.userId)
        .toSet();

    final updatedItemIds = items.map((item) => item.id).toSet();

    final batch = _firestore.batch();

    batch.update(expenseDocument, {
      ...GroupExpenseMapper.toFirestore(expense),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    for (final document in existingAllocationSnapshot.docs) {
      if (!updatedAllocationIds.contains(document.id)) {
        batch.delete(document.reference);
      }
    }

    for (final allocation in allocations) {
      final allocationDocument = expenseDocument
          .collection('allocations')
          .doc(allocation.userId);

      batch.set(allocationDocument, {
        ...GroupExpenseAllocationMapper.toFirestore(allocation),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }

    for (final document in existingItemSnapshot.docs) {
      if (!updatedItemIds.contains(document.id)) {
        batch.delete(document.reference);
      }
    }

    for (final item in items) {
      final itemDocument = expenseDocument.collection('items').doc(item.id);

      batch.set(itemDocument, {
        ...GroupExpenseItemMapper.toFirestore(item),
        'createdAt': FieldValue.serverTimestamp(),
      });
    }

    await batch.commit();
  }

  Future<void> deleteGroupExpense({
    required String groupId,
    required String expenseId,
  }) async {
    if (groupId.isEmpty || expenseId.isEmpty) {
      throw ArgumentError('The group expense reference is required.');
    }

    final expenseDocument = _expenses(groupId).doc(expenseId);

    final expenseSnapshot = await expenseDocument.get();

    if (!expenseSnapshot.exists) {
      throw StateError('The group expense could not be found.');
    }

    final expense = GroupExpenseMapper.fromFirestore(expenseSnapshot);

    if (expense.settlementStatus != GroupExpenseSettlementStatus.unsettled) {
      throw StateError('An expense with recorded payments cannot be deleted.');
    }

    final settlementSnapshot = await expenseDocument
        .collection('settlements')
        .limit(1)
        .get();

    if (settlementSnapshot.docs.isNotEmpty) {
      throw StateError('An expense with recorded payments cannot be deleted.');
    }

    final allocationSnapshot = await expenseDocument
        .collection('allocations')
        .get();

    final itemSnapshot = await expenseDocument.collection('items').get();

    final batch = _firestore.batch();

    for (final document in allocationSnapshot.docs) {
      batch.delete(document.reference);
    }

    for (final document in itemSnapshot.docs) {
      batch.delete(document.reference);
    }

    batch.delete(expenseDocument);

    await batch.commit();
  }

  Future<void> recordSettlement({
    required GroupExpenseSettlement settlement,
  }) async {
    final expenseDocument = _expenses(
      settlement.groupId,
    ).doc(settlement.expenseId);

    final allocationDocument = expenseDocument
        .collection('allocations')
        .doc(settlement.participantId);

    final settlementDocument = expenseDocument
        .collection('settlements')
        .doc(settlement.id);

    await _firestore.runTransaction((transaction) async {
      final existingSettlement = await transaction.get(settlementDocument);

      if (existingSettlement.exists) {
        return;
      }

      final expenseSnapshot = await transaction.get(expenseDocument);

      if (!expenseSnapshot.exists) {
        throw StateError('The group expense could not be found.');
      }

      final expenseData = expenseSnapshot.data();

      if (expenseData == null) {
        throw StateError('The group expense data is unavailable.');
      }

      if (expenseData['payerId'] != settlement.payerId) {
        throw StateError('Only the expense payer can record the payment.');
      }

      if (settlement.recordedBy != settlement.payerId) {
        throw StateError('Only the expense payer can record the payment.');
      }

      if (settlement.participantId == settlement.payerId) {
        throw StateError('The payer does not need to repay themselves.');
      }

      if (expenseData['currency'] != settlement.currency) {
        throw StateError('The settlement currency is invalid.');
      }

      final participantIds = List<String>.from(
        expenseData['participantIds'] as List<dynamic>? ?? const <dynamic>[],
      );

      if (!participantIds.contains(settlement.participantId)) {
        throw StateError(
          'The selected participant does not belong to this expense.',
        );
      }

      final allocationSnapshots =
          <String, DocumentSnapshot<Map<String, dynamic>>>{};

      for (final participantId in participantIds) {
        final reference = expenseDocument
            .collection('allocations')
            .doc(participantId);

        allocationSnapshots[participantId] = await transaction.get(reference);
      }

      final allocationSnapshot = allocationSnapshots[settlement.participantId];

      if (allocationSnapshot == null || !allocationSnapshot.exists) {
        throw StateError('The participant allocation could not be found.');
      }

      final allocationData = allocationSnapshot.data();

      if (allocationData == null) {
        throw StateError('The participant allocation is unavailable.');
      }

      final currentSettledMinor = allocationData['settledMinor'];

      final currentOutstandingMinor = allocationData['outstandingMinor'];

      if (currentSettledMinor is! int || currentOutstandingMinor is! int) {
        throw StateError('The participant allocation is invalid.');
      }

      if (currentOutstandingMinor <= 0) {
        throw StateError('This participant has already settled their share.');
      }

      if (settlement.amountMinor > currentOutstandingMinor) {
        throw ArgumentError('The payment exceeds the outstanding amount.');
      }

      final newSettledMinor = currentSettledMinor + settlement.amountMinor;

      final newOutstandingMinor =
          currentOutstandingMinor - settlement.amountMinor;

      final allocationStatus = newOutstandingMinor == 0
          ? 'settled'
          : 'partiallyPaid';

      var allSettled = true;

      for (final entry in allocationSnapshots.entries) {
        if (!entry.value.exists) {
          throw StateError(
            'One or more participant allocations are unavailable.',
          );
        }

        final data = entry.value.data();

        if (data == null) {
          throw StateError('One or more participant allocations are invalid.');
        }

        if (entry.key == settlement.payerId) {
          continue;
        }

        final outstandingMinor = entry.key == settlement.participantId
            ? newOutstandingMinor
            : data['outstandingMinor'];

        if (outstandingMinor is! int) {
          throw StateError('One or more participant allocations are invalid.');
        }

        if (outstandingMinor > 0) {
          allSettled = false;
        }
      }

      final expenseStatus = allSettled ? 'settled' : 'partiallySettled';

      transaction.set(settlementDocument, {
        ...GroupExpenseSettlementMapper.toFirestore(settlement),
        'createdAt': FieldValue.serverTimestamp(),
      });

      transaction.update(allocationDocument, {
        'settledMinor': newSettledMinor,
        'outstandingMinor': newOutstandingMinor,
        'status': allocationStatus,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      transaction.update(expenseDocument, {
        'settlementStatus': expenseStatus,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }
}
