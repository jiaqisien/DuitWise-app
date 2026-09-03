import '../../domain/entities/personal_transaction.dart';
import '../../domain/repositories/personal_transaction_repository.dart';


class CreatePersonalTransaction {
  CreatePersonalTransaction(this._repository);

  final PersonalTransactionRepository _repository;

  Future<String> call(PersonalTransaction transaction) {
    _validate(transaction);

    return _repository.createTransaction(transaction: transaction);
  }

  void _validate(PersonalTransaction transaction) {
    if (transaction.ownerId.trim().isEmpty) {
      throw ArgumentError('The transaction owner is required.');
    }

    if (transaction.amount.minorUnits <= 0) {
      throw ArgumentError('The transaction amount must be greater than zero.');
    }

    if (transaction.categoryId.trim().isEmpty) {
      throw ArgumentError('A transaction category is required.');
    }
  }
}
