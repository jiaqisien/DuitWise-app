import '../../domain/entities/group_expense_settlement.dart';
import '../../domain/repositories/group_expense_repository.dart';

class RecordGroupExpenseSettlement {
  const RecordGroupExpenseSettlement(this._repository);

  final GroupExpenseRepository _repository;

  Future<void> call({required GroupExpenseSettlement settlement}) async {
    if (settlement.amountMinor <= 0) {
      throw ArgumentError('The settlement amount must be greater than zero.');
    }

    if (settlement.participantId == settlement.payerId) {
      throw ArgumentError('The payer cannot record a payment for themselves.');
    }

    if (settlement.recordedBy != settlement.payerId) {
      throw StateError('Only the expense payer can record the payment.');
    }

    if (settlement.paidAt.isAfter(DateTime.now())) {
      throw ArgumentError('The payment date cannot be in the future.');
    }

    if ((settlement.note?.length ?? 0) > 500) {
      throw ArgumentError('The note must not exceed 500 characters.');
    }

    await _repository.recordSettlement(settlement: settlement);
  }
}
