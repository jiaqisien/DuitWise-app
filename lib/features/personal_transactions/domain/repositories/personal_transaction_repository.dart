import '../entities/personal_transaction.dart';

abstract interface class PersonalTransactionRepository {
  Stream<List<PersonalTransaction>> watchTransactions({
    required String ownerId,
  });

  Future<PersonalTransaction?> getTransaction({
    required String ownerId,
    required String transactionId,
  });

  Future<String> createTransaction({required PersonalTransaction transaction});

  Future<void> updateTransaction({required PersonalTransaction transaction});

  Future<void> deleteTransaction({
    required String ownerId,
    required String transactionId,
  });
}
