import '../../../../core/domain/value_objects/money.dart';
import 'personal_transaction_enums.dart';
import 'personal_receipt_details.dart';

class PersonalTransaction {
  PersonalTransaction({
    required this.id,
    required this.ownerId,
    required this.type,
    required this.amount,
    required this.occurredAt,
    required this.categoryId,
    required this.paymentMethod,
    required this.source,
    required this.status,
    required this.aiAssisted,
    this.note,
    this.receiptDetails,
    this.groupId,
    this.groupExpenseId,
    this.settlementId,
    this.recurringExpenseId,
    this.synchronisationKey,
    this.createdAt,
    this.updatedAt,
  }) : assert(ownerId != ''),
       assert(categoryId != ''),
       assert(amount.minorUnits > 0);

  final String id;
  final String ownerId;
  final PersonalTransactionType type;
  final Money amount;
  final DateTime occurredAt;
  final String categoryId;
  final PaymentMethod paymentMethod;
  final String? note;
  final PersonalReceiptDetails? receiptDetails;
  final PersonalTransactionSource source;
  final String? groupId;
  final String? groupExpenseId;
  final String? settlementId;
  final String? recurringExpenseId;
  final String? synchronisationKey;
  final PersonalTransactionStatus status;
  final bool aiAssisted;
  final DateTime? createdAt;
  final DateTime? updatedAt;
}
