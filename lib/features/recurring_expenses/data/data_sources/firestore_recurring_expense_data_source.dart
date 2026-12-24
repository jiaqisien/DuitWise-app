// This data source stores recurring expense schedules in Firestore.

import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/entities/recurring_expense.dart';
import '../mappers/recurring_expense_mapper.dart';

class FirestoreRecurringExpenseDataSource {
  FirestoreRecurringExpenseDataSource(this._firestore);

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> _recurringExpenses(String ownerId) {
    return _firestore
        .collection('users')
        .doc(ownerId)
        .collection('recurringExpenses');
  }

  Stream<List<RecurringExpense>> watchRecurringExpenses({
    required String ownerId,
  }) {
    return _recurringExpenses(ownerId)
        .orderBy('nextDueAt')
        .snapshots()
        .map(
          (snapshot) =>
              snapshot.docs.map(RecurringExpenseMapper.fromFirestore).toList(),
        );
  }

  Future<RecurringExpense?> getRecurringExpense({
    required String ownerId,
    required String recurringExpenseId,
  }) async {
    final document = await _recurringExpenses(
      ownerId,
    ).doc(recurringExpenseId).get();

    if (!document.exists) {
      return null;
    }

    return RecurringExpenseMapper.fromFirestore(document);
  }

  Future<String> createRecurringExpense({
    required RecurringExpense recurringExpense,
  }) async {
    final document = _recurringExpenses(recurringExpense.ownerId).doc();

    await document.set({
      ...RecurringExpenseMapper.toFirestore(recurringExpense),
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    return document.id;
  }

  Future<void> updateRecurringExpense({
    required RecurringExpense recurringExpense,
  }) {
    if (recurringExpense.id.isEmpty) {
      throw ArgumentError(
        'A recurring-expense ID is required when updating a schedule.',
      );
    }

    return _recurringExpenses(
      recurringExpense.ownerId,
    ).doc(recurringExpense.id).update({
      ...RecurringExpenseMapper.toFirestore(recurringExpense),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> deleteRecurringExpense({
    required String ownerId,
    required String recurringExpenseId,
  }) {
    if (recurringExpenseId.isEmpty) {
      throw ArgumentError(
        'A recurring-expense ID is required when deleting a schedule.',
      );
    }

    return _recurringExpenses(ownerId).doc(recurringExpenseId).delete();
  }

  Future<void> setRecurringExpenseActive({
    required String ownerId,
    required String recurringExpenseId,
    required bool active,
  }) {
    if (recurringExpenseId.isEmpty) {
      throw ArgumentError(
        'A recurring-expense ID is required when changing its status.',
      );
    }

    return _recurringExpenses(ownerId).doc(recurringExpenseId).update({
      'active': active,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
}
