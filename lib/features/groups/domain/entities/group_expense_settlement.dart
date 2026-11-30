import '../../../personal_transactions/domain/entities/personal_transaction_enums.dart';

class GroupExpenseSettlement {
  const GroupExpenseSettlement({
    required this.id,
    required this.groupId,
    required this.expenseId,
    required this.payerId,
    required this.participantId,
    required this.amountMinor,
    required this.currency,
    required this.paymentMethod,
    required this.paidAt,
    required this.recordedBy,
    this.note,
    this.createdAt,
  }) : assert(id != ''),
       assert(groupId != ''),
       assert(expenseId != ''),
       assert(payerId != ''),
       assert(participantId != ''),
       assert(amountMinor > 0),
       assert(currency != ''),
       assert(recordedBy != '');

  final String id;
  final String groupId;
  final String expenseId;
  final String payerId;
  final String participantId;
  final int amountMinor;
  final String currency;
  final PaymentMethod paymentMethod;
  final DateTime paidAt;
  final String recordedBy;
  final String? note;
  final DateTime? createdAt;
}
