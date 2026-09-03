import '../../domain/entities/personal_transaction.dart';
import '../../domain/repositories/personal_transaction_repository.dart';

class WatchPersonalTransactions {
  WatchPersonalTransactions(this._repository);

  final PersonalTransactionRepository _repository;

  Stream<List<PersonalTransaction>> call({required String ownerId}) {
    if (ownerId.trim().isEmpty) {
      throw ArgumentError('The transaction owner is required.');
    }

    return _repository.watchTransactions(ownerId: ownerId);
  }
}
