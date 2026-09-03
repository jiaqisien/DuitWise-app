import '../../domain/repositories/personal_transaction_repository.dart';

class DeletePersonalTransaction {
  DeletePersonalTransaction(this._repository);

  final PersonalTransactionRepository _repository;

  Future<void> call({required String ownerId, required String transactionId}) {
    if (ownerId.trim().isEmpty || transactionId.trim().isEmpty) {
      throw ArgumentError('The owner ID and transaction ID are required.');
    }

    return _repository.deleteTransaction(
      ownerId: ownerId,
      transactionId: transactionId,
    );
  }
}
