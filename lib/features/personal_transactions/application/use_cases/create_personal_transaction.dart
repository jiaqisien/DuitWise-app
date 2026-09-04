import '../../domain/entities/personal_transaction.dart';
import '../../domain/repositories/personal_transaction_repository.dart';
import '../../domain/entities/transaction_category.dart';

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

    if (!PredefinedTransactionCategories.isValid(
      categoryId: transaction.categoryId,
      type: transaction.type,
    )) {
      throw ArgumentError(
        'The selected category is not valid for this transaction type.',
      );
    }
  }
}
