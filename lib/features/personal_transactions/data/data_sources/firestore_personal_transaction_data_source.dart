// This data source reads and writes personal transactions in Firestore.

import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/entities/personal_transaction.dart';
import '../mappers/personal_transaction_mapper.dart';

class FirestorePersonalTransactionDataSource {
  FirestorePersonalTransactionDataSource(this._firestore);

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> _transactions(String ownerId) {
    return _firestore
        .collection('users')
        .doc(ownerId)
        .collection('personalTransactions');
  }

  Stream<List<PersonalTransaction>> watchTransactions({
    required String ownerId,
  }) {
    return _transactions(ownerId)
        .orderBy('occurredAt', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map(PersonalTransactionMapper.fromFirestore)
              .toList(),
        );
  }

  Future<PersonalTransaction?> getTransaction({
    required String ownerId,
    required String transactionId,
  }) async {
    final document = await _transactions(ownerId).doc(transactionId).get();

    if (!document.exists) {
      return null;
    }

    return PersonalTransactionMapper.fromFirestore(document);
  }

  Future<String> createTransaction({
    required PersonalTransaction transaction,
  }) async {
    final document = _transactions(transaction.ownerId).doc();

    await document.set({
      ...PersonalTransactionMapper.toFirestore(transaction),
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    return document.id;
  }

  Future<void> updateTransaction({required PersonalTransaction transaction}) {
    if (transaction.id.isEmpty) {
      throw ArgumentError(
        'A transaction ID is required when updating a transaction.',
      );
    }

    return _transactions(transaction.ownerId).doc(transaction.id).update({
      ...PersonalTransactionMapper.toFirestore(transaction),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> deleteTransaction({
    required String ownerId,
    required String transactionId,
  }) {
    if (transactionId.isEmpty) {
      throw ArgumentError(
        'A transaction ID is required when deleting a transaction.',
      );
    }

    return _transactions(ownerId).doc(transactionId).delete();
  }
}
