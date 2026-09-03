import '../../domain/entities/personal_transaction.dart';
import '../../domain/repositories/personal_transaction_repository.dart';

class UpdatePersonalTransaction {
  UpdatePersonalTransaction(this._repository);

  final PersonalTransactionRepository _repository;

  Future<void> call(PersonalTransaction transaction) {
    if (transaction.id.trim().isEmpty) {
      throw ArgumentError('The transaction ID is required.');
    }

    if (transaction.ownerId.trim().isEmpty) {
      throw ArgumentError('The transaction owner is required.');
    }

    if (transaction.amount.minorUnits <= 0) {
      throw ArgumentError('The transaction amount must be greater than zero.');
    }

    if (transaction.categoryId.trim().isEmpty) {
      throw ArgumentError('A transaction category is required.');
    }

    return _repository.updateTransaction(transaction: transaction);
  }
}
