import '../../domain/entities/personal_transaction.dart';
import '../../domain/repositories/personal_transaction_repository.dart';
import '../../domain/entities/transaction_category.dart';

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

    if (!PredefinedTransactionCategories.isValid(
      categoryId: transaction.categoryId,
      type: transaction.type,
    )) {
      throw ArgumentError(
        'The selected category is not valid for this transaction type.',
      );
    }

    return _repository.updateTransaction(transaction: transaction);
  }
}
