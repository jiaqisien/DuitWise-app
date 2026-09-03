import '../../domain/entities/personal_transaction.dart';
import '../../domain/repositories/personal_transaction_repository.dart';

class GetPersonalTransaction {
  GetPersonalTransaction(this._repository);

  final PersonalTransactionRepository _repository;

  Future<PersonalTransaction?> call({
    required String ownerId,
    required String transactionId,
  }) {
    if (ownerId.trim().isEmpty || transactionId.trim().isEmpty) {
      throw ArgumentError('The owner ID and transaction ID are required.');
    }

    return _repository.getTransaction(
      ownerId: ownerId,
      transactionId: transactionId,
    );
  }
}
