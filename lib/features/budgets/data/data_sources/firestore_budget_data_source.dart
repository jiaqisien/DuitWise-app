// This data source reads and writes each user's budgets in Firestore.

import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/entities/budget.dart';
import '../mappers/budget_mapper.dart';

class FirestoreBudgetDataSource {
  FirestoreBudgetDataSource(this._firestore);

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> _budgets(String ownerId) {
    return _firestore.collection('users').doc(ownerId).collection('budgets');
  }

  Stream<List<Budget>> watchBudgets({required String ownerId}) {
    return _budgets(ownerId)
        .orderBy('startAt', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs.map(BudgetMapper.fromFirestore).toList(),
        );
  }

  Future<Budget?> getBudget({
    required String ownerId,
    required String budgetId,
  }) async {
    final document = await _budgets(ownerId).doc(budgetId).get();

    if (!document.exists) {
      return null;
    }

    return BudgetMapper.fromFirestore(document);
  }

  Future<String> createBudget({required Budget budget}) async {
    final document = _budgets(budget.ownerId).doc();

    await document.set({
      ...BudgetMapper.toFirestore(budget),
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    return document.id;
  }

  Future<void> updateBudget({required Budget budget}) {
    if (budget.id.isEmpty) {
      throw ArgumentError('A budget ID is required when updating a budget.');
    }

    return _budgets(budget.ownerId).doc(budget.id).update({
      ...BudgetMapper.toFirestore(budget),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> deleteBudget({
    required String ownerId,
    required String budgetId,
  }) {
    if (budgetId.isEmpty) {
      throw ArgumentError('A budget ID is required when deleting a budget.');
    }

    return _budgets(ownerId).doc(budgetId).delete();
  }

  Future<void> setBudgetActive({
    required String ownerId,
    required String budgetId,
    required bool active,
  }) {
    if (budgetId.isEmpty) {
      throw ArgumentError('A budget ID is required when changing its status.');
    }

    return _budgets(ownerId).doc(budgetId).update({
      'active': active,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
}
