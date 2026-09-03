import '../../domain/entities/personal_transaction.dart';
import '../../domain/repositories/personal_transaction_repository.dart';
import '../data_sources/firestore_personal_transaction_data_source.dart';

class FirestorePersonalTransactionRepository
    implements PersonalTransactionRepository {
  FirestorePersonalTransactionRepository(this._dataSource);

  final FirestorePersonalTransactionDataSource _dataSource;

  @override
  Stream<List<PersonalTransaction>> watchTransactions({
    required String ownerId,
  }) {
    return _dataSource.watchTransactions(ownerId: ownerId);
  }

  @override
  Future<PersonalTransaction?> getTransaction({
    required String ownerId,
    required String transactionId,
  }) {
    return _dataSource.getTransaction(
      ownerId: ownerId,
      transactionId: transactionId,
    );
  }

  @override
  Future<String> createTransaction({required PersonalTransaction transaction}) {
    return _dataSource.createTransaction(transaction: transaction);
  }

  @override
  Future<void> updateTransaction({required PersonalTransaction transaction}) {
    return _dataSource.updateTransaction(transaction: transaction);
  }

  @override
  Future<void> deleteTransaction({
    required String ownerId,
    required String transactionId,
  }) {
    return _dataSource.deleteTransaction(
      ownerId: ownerId,
      transactionId: transactionId,
    );
  }
}
